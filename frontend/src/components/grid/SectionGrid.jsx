import TableCard from "@/components/card/TableCard";
import { useCols, useIsLandscape } from "@/utils/responsive";

export default function SectionGrid({ tables }) {
  const cols = useCols();
  const isLandscape = useIsLandscape();
  const aspectRatio = isLandscape ? "1 / 1" : "0.85 / 1";

  if (!tables || tables.length === 0) return null;

  return (
    <div
      data-testid="section-grid"
      className="grid gap-2"
      style={{ gridTemplateColumns: `repeat(${cols}, minmax(0, 1fr))` }}
    >
      {tables.map((table) => (
        <div key={table.code} style={{ aspectRatio }}>
          <TableCard table={table} />
        </div>
      ))}
    </div>
  );
}
