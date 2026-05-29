import { getCardColors } from "@/utils/categories";
import CategoryDots from "@/components/card/CategoryDots";
import AvailableCard from "@/components/card/AvailableCard";
import ReservedCard from "@/components/card/ReservedCard";
import OccupiedCard from "@/components/card/OccupiedCard";

export default function TableCard({ table }) {
  const { background, border } = getCardColors(table.categories);
  const hasCat = table.categories && table.categories.length > 0;

  let content;
  switch (table.status) {
    case "reserved":
      content = <ReservedCard table={table} />;
      break;
    case "occupied":
      content = <OccupiedCard table={table} />;
      break;
    default:
      content = <AvailableCard table={table} />;
  }

  return (
    <div
      data-testid={`table-card-${table.code}`}
      className="relative rounded-2xl overflow-hidden"
      style={{
        backgroundColor: background,
        border: `${hasCat ? "2px" : "1px"} solid ${border}`,
        boxShadow: "0 2px 6px rgba(0,0,0,0.08)",
        aspectRatio: undefined,
      }}
    >
      {content}

      {/* Category dots — positioned beside code badge area */}
      {table.categories && table.categories.length > 0 && (
        <div className="absolute right-2 top-1/2 -translate-y-1/2">
          <CategoryDots categories={table.categories} />
        </div>
      )}
    </div>
  );
}
