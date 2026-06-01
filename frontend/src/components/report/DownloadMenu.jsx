/**
 * DownloadMenu — Excel / CSV / PDF dropdown (CR-0015).
 *
 * CR-0021 (Δ-20): receives the active `typeFilter` so exports match
 * the on-screen toggle ("waiting" by default, "all" when "Include
 * occupied durations" is ON).
 */
import { Download } from "lucide-react";
import {
  DropdownMenu,
  DropdownMenuTrigger,
  DropdownMenuContent,
  DropdownMenuItem,
} from "@/components/ui/dropdown-menu";
import { exportUrl } from "@/api/reports";

export default function DownloadMenu({ tab, from, to, typeFilter = "waiting" }) {
  const open = (fmt) => {
    const url = exportUrl(tab, from, to, fmt, typeFilter);
    window.open(url, "_blank");
  };
  return (
    <DropdownMenu>
      <DropdownMenuTrigger asChild>
        <button
          data-testid="download-trigger"
          className="flex items-center gap-1 text-sm font-medium"
          style={{ color: "#2563EB" }}
        >
          <Download size={16} />
          Download
        </button>
      </DropdownMenuTrigger>
      <DropdownMenuContent align="end" data-testid="download-menu">
        <DropdownMenuItem
          data-testid="download-xlsx"
          onClick={() => open("xlsx")}
        >
          Excel (.xlsx)
        </DropdownMenuItem>
        <DropdownMenuItem
          data-testid="download-csv"
          onClick={() => open("csv")}
        >
          CSV (.csv)
        </DropdownMenuItem>
        <DropdownMenuItem
          data-testid="download-pdf"
          onClick={() => open("pdf")}
        >
          PDF (.pdf)
        </DropdownMenuItem>
      </DropdownMenuContent>
    </DropdownMenu>
  );
}
