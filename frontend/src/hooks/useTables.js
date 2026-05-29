import { useQuery } from "@tanstack/react-query";
import { listTables } from "@/api/tables";
import useAppStore from "@/store/useAppStore";
import { useEffect } from "react";

export default function useTables() {
  const setTables = useAppStore((s) => s.setTables);

  const query = useQuery({
    queryKey: ["tables"],
    queryFn: listTables,
    staleTime: 5000,
  });

  useEffect(() => {
    if (query.data) {
      setTables(query.data);
    }
  }, [query.data, setTables]);

  return query;
}
