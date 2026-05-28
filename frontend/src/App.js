import { BrowserRouter, Route, Routes } from "react-router-dom";
import { QueryClient, QueryClientProvider } from "@tanstack/react-query";

import "@/App.css";
import HomePage from "@/pages/HomePage";

// Single shared QueryClient — used by all useQuery / useMutation calls.
// Defaults align with /app/docs/16_realtime_timer_strategy.md §3:
//   10-second background polling, refetch on focus, 5s staleTime.
const queryClient = new QueryClient({
  defaultOptions: {
    queries: {
      refetchOnWindowFocus: true,
      staleTime: 5_000,
      retry: 1,
    },
  },
});

function App() {
  return (
    <QueryClientProvider client={queryClient}>
      <BrowserRouter>
        <Routes>
          <Route path="/" element={<HomePage />} />
          {/* /reports lands in Phase I */}
        </Routes>
      </BrowserRouter>
    </QueryClientProvider>
  );
}

export default App;
