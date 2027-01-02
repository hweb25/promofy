// Downloads three Unsplash photos per blog post through the official API.
//
//   UNSPLASH_ACCESS_KEY=... node scripts/blog-photos/fetch.mjs [post-id ...]
//
// For each post in queries.json it runs one search per query, takes the first
// landscape photo not used by any other post, saves it as WebP
// (public/blog/photos/<post>-<n>.webp at 1200×675 and -640.webp at 640×360)
// and records the photographer in src/lib/blog/photos.json, which the blog
// reads for the credit line. Posts already in photos.json are skipped, so a
// run stopped by the rate limit can simply be started again.
//
// The key is read from the environment only. Never commit it.

import { readFile, writeFile, mkdir } from "node:fs/promises";
import { existsSync } from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import sharp from "sharp";

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "../..");
const queriesFile = path.join(root, "scripts/blog-photos/queries.json");
const manifestFile = path.join(root, "src/lib/blog/photos.json");
const outputDir = path.join(root, "public/blog/photos");
const api = "https://api.unsplash.com";

const accessKey = process.env.UNSPLASH_ACCESS_KEY;
if (!accessKey) {
  console.error("Set UNSPLASH_ACCESS_KEY (free key from unsplash.com/developers).");
  process.exit(1);
}

const queries = JSON.parse(await readFile(queriesFile, "utf8"));
const manifest = existsSync(manifestFile) ? JSON.parse(await readFile(manifestFile, "utf8")) : {};
const onlyThese = process.argv.slice(2);

const usedPhotoIds = new Set(
  Object.values(manifest)
    .flat()
    .map((photo) => photo.id),
);

class RateLimited extends Error {}

async function unsplash(url) {
  const response = await fetch(url, { headers: { Authorization: `Client-ID ${accessKey}`, "Accept-Version": "v1" } });
  if (response.status === 403 || response.status === 429) throw new RateLimited(`Rate limit reached (${response.status}).`);
  if (!response.ok) throw new Error(`${response.status} ${response.statusText} for ${url}`);
  return response.json();
}

async function pickPhoto(query) {
  const params = new URLSearchParams({
    query,
    orientation: "landscape",
    content_filter: "high",
    per_page: "20",
  });
  const result = await unsplash(`${api}/search/photos?${params}`);
  return result.results.find((photo) => !usedPhotoIds.has(photo.id) && !photo.premium && !photo.plus);
}

async function savePhoto(photo, baseName) {
  const sourceUrl = `${photo.urls.raw}&w=1600&h=900&fit=crop&crop=entropy&fm=jpg&q=85`;
  const response = await fetch(sourceUrl);
  if (!response.ok) throw new Error(`Download failed for ${photo.id}: ${response.status}`);
  const source = Buffer.from(await response.arrayBuffer());

  await sharp(source).resize(1200, 675, { fit: "cover" }).webp({ quality: 78 }).toFile(path.join(outputDir, `${baseName}.webp`));
  await sharp(source).resize(640, 360, { fit: "cover" }).webp({ quality: 74 }).toFile(path.join(outputDir, `${baseName}-640.webp`));

  // Unsplash asks API clients to report each photo that is actually used.
  await unsplash(photo.links.download_location);
}

const referral = "utm_source=promofy&utm_medium=referral";

await mkdir(outputDir, { recursive: true });

let added = 0;
try {
  for (const [postId, postQueries] of Object.entries(queries)) {
    if (onlyThese.length > 0 && !onlyThese.includes(postId)) continue;
    if (manifest[postId]?.length === postQueries.length) continue;

    const photos = [];
    for (const [index, query] of postQueries.entries()) {
      const photo = await pickPhoto(query);
      if (!photo) {
        console.warn(`No free photo for "${query}" (${postId}). Change the query and run again.`);
        continue;
      }
      const file = `${postId}-${index + 1}`;
      await savePhoto(photo, file);
      usedPhotoIds.add(photo.id);
      photos.push({
        id: photo.id,
        file,
        query,
        altEn: photo.alt_description ?? "",
        author: photo.user.name,
        authorUrl: `${photo.user.links.html}?${referral}`,
        photoUrl: `${photo.links.html}?${referral}`,
      });
    }

    if (photos.length === postQueries.length) {
      manifest[postId] = photos;
      added += 1;
      await writeFile(manifestFile, JSON.stringify(manifest, null, 2) + "\n");
      console.log(`${postId}: ${photos.map((photo) => photo.author).join(", ")}`);
    }
  }
} catch (error) {
  if (!(error instanceof RateLimited)) throw error;
  console.warn(`${error.message} Run the script again in an hour; finished posts are kept.`);
}

console.log(`Done: ${added} posts added, ${Object.keys(manifest).length} of ${Object.keys(queries).length} have photos.`);
