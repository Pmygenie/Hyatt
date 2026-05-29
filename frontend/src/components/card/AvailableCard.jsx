import { Plus } from "lucide-react";

export default function AvailableCard({ table }) {
  return (
    <div
      data-testid={`available-card-${table.code}`}
      className="flex flex-col items-center justify-center h-full gap-3 py-4"
    >
      <div
        data-testid={`code-badge-${table.code}`}
        className="px-4 py-1.5 rounded-full"
        style={{ backgroundColor: "#D0D0D0" }}
      >
        <span className="text-sm font-bold" style={{ color: "#424242" }}>
          {table.code}
        </span>
      </div>

      <div
        data-testid={`plus-icon-${table.code}`}
        className="flex items-center justify-center rounded-full"
        style={{ width: 44, height: 44, backgroundColor: "#BDBDBD" }}
      >
        <Plus size={20} color="#FFFFFF" strokeWidth={2.5} />
      </div>
    </div>
  );
}
