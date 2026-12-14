import { ComparePage } from "@/components/compare/ComparePage";
import { compareMetadata } from "@/lib/compare";

export const metadata = compareMetadata("es");

export default function Page() {
  return <ComparePage lang="es" />;
}
