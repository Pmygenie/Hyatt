import useFilteredTables from "@/hooks/useFilteredTables";
import useAppStore from "@/store/useAppStore";
import SectionGrid from "@/components/grid/SectionGrid";
import DottedDivider from "@/components/grid/DottedDivider";
import AddExtraTableButton from "@/components/controls/AddExtraTableButton";
import TableCard from "@/components/card/TableCard";

const SECTION_IDS = [0, 1, 2, 3, 4];

export default function TableGrid() {
  const breakfastStarted = useAppStore((s) => s.appState?.breakfast_started);
  const selectedMode = useAppStore((s) => s.selectedMode);
  const { mode, sections, dynamic, flat } = useFilteredTables();

  // Phase H Δ-13 — `Waiting` mode: single horizontal scrolling row,
  // no sections, no dividers, no NR header, no AddExtra. Doc 06 §6.
  if (mode === "Waiting") {
    if (flat.length === 0) {
      return (
        <div
          data-testid="empty-waiting"
          className="px-3 py-12 text-center text-sm"
          style={{ color: "#6B7280" }}
        >
          No tables waiting.
        </div>
      );
    }
    return (
      <div
        data-testid="table-grid-waiting"
        className="px-3 py-4 flex gap-2 overflow-x-auto"
        style={{ scrollSnapType: "x mandatory" }}
      >
        {flat.map((table) => (
          <div
            key={table.code}
            className="shrink-0"
            style={{ width: 160, scrollSnapAlign: "start" }}
          >
            <TableCard table={table} />
          </div>
        ))}
      </div>
    );
  }

  const nonEmptySections = SECTION_IDS.filter(
    (id) => sections[id] && sections[id].length > 0
  );

  // Phase H Δ-13 — Add Extra Table visibility tightened: breakfast started
  // AND no status mode tab active. U-02 resolved. Doc 06 §6.
  const showAddExtra = !!breakfastStarted && selectedMode === null;

  // NR header label is shown ONLY when selectedMode === null (doc 06 §6).
  const showNRLabel = selectedMode === null;

  const emptyEverywhere =
    nonEmptySections.length === 0 && dynamic.length === 0;

  return (
    <div data-testid="table-grid" className="px-3 py-4">
      {emptyEverywhere && (
        <div
          data-testid="empty-results"
          className="px-3 py-12 text-center text-sm"
          style={{ color: "#6B7280" }}
        >
          No tables match the current filters.
        </div>
      )}

      {nonEmptySections.map((sectionId, index) => (
        <div key={sectionId}>
          {index > 0 && <DottedDivider />}
          <SectionGrid tables={sections[sectionId]} />
        </div>
      ))}

      {/* NR section (dynamic tables) */}
      {dynamic.length > 0 && (
        <>
          <DottedDivider />
          <div data-testid="nr-section">
            {showNRLabel && (
              <div
                data-testid="nr-label"
                className="px-3 pt-0.5 pb-1 text-sm font-semibold"
                style={{ color: "#424242" }}
              >
                NR
              </div>
            )}
            <SectionGrid tables={dynamic} />
          </div>
        </>
      )}

      {/* Divider above "Add Extra Table" */}
      {showAddExtra && (
        <>
          <DottedDivider />
          <AddExtraTableButton visible={showAddExtra} />
        </>
      )}
    </div>
  );
}
