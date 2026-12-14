// Puts the promofy.com.mx DNS records in place on Cloudflare (DOMINIO.md, section 1):
//   @    A      185.199.108-111.153   landing on GitHub Pages
//   www  CNAME  hweb25.github.io      redirects to promofy.com.mx
//   app  A      the VPS               dashboard
// All "DNS only" (grey cloud): GitHub and Let's Encrypt must see the real addresses.
//
// Only A, AAAA and CNAME records on those three names are changed; MX, TXT
// (mail, Resend, verifications) and every other name are left alone.
// Run again any time: records already right are not touched.
//
//   CLOUDFLARE_API_TOKEN=… node scripts/cloudflare/dns.mjs [--dry-run]
// Optional: ZONE (promofy.com.mx), VPS_IP (187.4.215.92), CLOUDFLARE_ZONE_ID.

process.on('uncaughtException', (e) => {
  console.error(`Cloudflare: ${e.message}`);
  process.exit(1);
});

const token = process.env.CLOUDFLARE_API_TOKEN;
const zoneName = process.env.ZONE || 'promofy.com.mx';
const vpsIp = process.env.VPS_IP || '187.4.215.92';
const dryRun = process.argv.includes('--dry-run');
if (!token) {
  console.error('CLOUDFLARE_API_TOKEN is not set.');
  process.exit(1);
}

const api = async (method, path, body) => {
  const res = await fetch(`https://api.cloudflare.com/client/v4${path}`, {
    method,
    headers: { Authorization: `Bearer ${token}`, 'Content-Type': 'application/json' },
    body: body ? JSON.stringify(body) : undefined,
  });
  const json = await res.json().catch(() => ({}));
  if (!res.ok || json.success === false) {
    const why = (json.errors || []).map((e) => `${e.code} ${e.message}`).join('; ') || res.status;
    throw new Error(`${method} ${path.split('?')[0]}: ${why}`);
  }
  return json.result;
};

let zoneId = process.env.CLOUDFLARE_ZONE_ID;
if (!zoneId) {
  const zones = await api('GET', `/zones?name=${encodeURIComponent(zoneName)}`);
  if (!zones.length) {
    console.error(`The token cannot see ${zoneName}. Create it with the "Edit zone DNS" template for that zone.`);
    process.exit(1);
  }
  zoneId = zones[0].id;
}

const fqdn = (n) => (n === '@' ? zoneName : `${n}.${zoneName}`);
const wanted = [
  ...['185.199.108.153', '185.199.109.153', '185.199.110.153', '185.199.111.153'].map((ip) => ({ type: 'A', name: '@', content: ip })),
  { type: 'CNAME', name: 'www', content: 'hweb25.github.io' },
  { type: 'A', name: 'app', content: vpsIp },
].map((r) => ({ ...r, name: fqdn(r.name), proxied: false, ttl: 1 }));

const managedNames = new Set(wanted.map((r) => r.name));
const managedTypes = new Set(['A', 'AAAA', 'CNAME']);
const all = await api('GET', `/zones/${zoneId}/dns_records?per_page=500`);
const current = all.filter((r) => managedNames.has(r.name) && managedTypes.has(r.type));
const same = (a, b) => a.type === b.type && a.name === b.name && a.content.toLowerCase() === b.content.toLowerCase();

const actions = [];
for (const r of current) {
  const want = wanted.find((w) => same(w, r));
  if (!want) actions.push({ op: 'delete', rec: r });
  else if (r.proxied) actions.push({ op: 'grey', rec: r });
}
for (const w of wanted) {
  if (!current.some((r) => same(w, r))) actions.push({ op: 'create', rec: w });
}

const label = (r) => `${r.type.padEnd(5)} ${r.name.padEnd(22)} ${r.content}${r.proxied ? ' (proxied)' : ''}`;
if (!actions.length) {
  console.log(`${zoneName}: all records are already right.`);
} else {
  // Deletes first: Cloudflare refuses a CNAME next to an A/AAAA on the same name.
  const order = { delete: 0, grey: 1, create: 2 };
  actions.sort((a, b) => order[a.op] - order[b.op]);
  for (const { op, rec } of actions) {
    const verb = { delete: 'Delete     ', grey: 'DNS only   ', create: 'Create     ' }[op];
    console.log(`${dryRun ? '[dry run] ' : ''}${verb} ${label(rec)}`);
    if (dryRun) continue;
    if (op === 'delete') await api('DELETE', `/zones/${zoneId}/dns_records/${rec.id}`);
    if (op === 'grey') await api('PATCH', `/zones/${zoneId}/dns_records/${rec.id}`, { proxied: false });
    if (op === 'create') await api('POST', `/zones/${zoneId}/dns_records`, { type: rec.type, name: rec.name, content: rec.content, proxied: false, ttl: 1 });
  }
}

const after = dryRun ? current : (await api('GET', `/zones/${zoneId}/dns_records?per_page=500`)).filter((r) => managedNames.has(r.name) && managedTypes.has(r.type));
console.log('\nNow:');
for (const r of after.sort((a, b) => a.name.localeCompare(b.name) || a.content.localeCompare(b.content))) console.log('  ' + label(r));
