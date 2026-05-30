import TableCard from "@/components/card/TableCard";
import { useCols } from "@/utils/responsive";

export default function SectionGrid({ tables }) {
  const cols = useCols();

  if (!tables || tables.length === 0) return null;

  // Per CR-0011 Q-A: cards have bounded heights + uniform row sizing so
  // content never overflows and every row in a section is the same height.
  return (
    <div
      data-testid="section-grid"
      className="grid gap-2"
      style={{
        gridTemplateColumns: `repeat(${cols}, minmax(0, 1fr))`,
        gridAutoRows: "1fr",
      }}
    >
      {tables.map((table) => (
        <div
          key={table.code}
          style={{
            aspectRatio: "4 / 5",
            minHeight: 130,
            maxHeight: 180,
          }}
        >
          <TableCard table={table} />
        </div>
      ))}
    </div>
  );
}
