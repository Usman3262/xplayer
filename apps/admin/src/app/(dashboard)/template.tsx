import type { ReactNode } from "react";

/**
 * Re-mounted on every navigation (unlike layout.tsx), so each page settles in
 * with the short `page-enter` animation (opacity + 8px rise, 260 ms; none under
 * reduced motion). The sidebar and top bar stay put.
 */
export default function DashboardTemplate({ children }: { children: ReactNode }) {
  return <div className="page-enter flex flex-1 flex-col gap-8">{children}</div>;
}
