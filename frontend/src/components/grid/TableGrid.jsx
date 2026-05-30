import { useMemo } from "react";
import useAppStore from "@/store/useAppStore";
import { bucketBySection } from "@/utils/sections";
import SectionGrid from "@/components/grid/SectionGrid";
import DottedDivider from "@/components/grid/DottedDivider";
import AddExtraTableButton from "@/components/controls/AddExtraTableButton";

const SECTION_IDS = [0, 1, 2, 3, 4];

export default function TableGrid() {
  const tables = useAppStore((s) => s.tables);
  const breakfastStarted = useAppStore((s) => s.appState?.breakfast_started);

  const tablesList = useMemo(() => {
    return Object.values(tables).sort((a, b) => {
      const sa = a.sort_order ?? 999999;
      const sb = b.sort_order ?? 999999;
      if (sa !== sb) return sa - sb;
      return a.code.localeCompare(b.code);
    });
  }, [tables]);

  const { sections, dynamic } = useMemo(
    () => bucketBySection(tablesList),
    [tablesList],
  );

  const nonEmptySections = SECTION_IDS.filter(
    (id) => sections[id] && sections[id].length > 0,
  );

  // CR-0011 Issue #7 — "+ Add Extra Table" visibility:
  // breakfast started AND no filters active. Status/category/search filters
  // arrive in Phase H; for now treat as never-active.
  const showAddExtra = !!breakfastStarted;

  return (
    <div data-testid="table-grid" className="px-3 py-4">
      {nonEmptySections.map((sectionId, index) => (
        <div key={sectionId}>
          {index > 0 && <DottedDivider />}
          <SectionGrid tables={sections[sectionId]} />
        </div>
      ))}

      {/* NR section (dynamic tables) — CR-0011 Issue #7: NR label */}
      {dynamic.length > 0 && (
        <>
          <DottedDivider />
          <div data-testid="nr-section">
            <div
              data-testid="nr-label"
              className="px-3 pt-0.5 pb-1 text-sm font-semibold"
              style={{ color: "#424242" }}
            >
              NR
            </div>
            <SectionGrid tables={dynamic} />
          </div>
        </>
      )}

      {/* Divider above "Add Extra Table" — CR-0011 Issue #6 */}
      {showAddExtra && (
        <>
          <DottedDivider />
          <AddExtraTableButton visible={showAddExtra} />
        </>
      )}
    </div>
  );
}
