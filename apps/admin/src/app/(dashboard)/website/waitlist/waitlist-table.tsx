"use client";

import { Download, Trash2 } from "lucide-react";
import { useTransition } from "react";
import { toast } from "sonner";

import { EmptyState } from "@/components/states";
import { Button } from "@/components/ui/button";

import { deleteWaitlistEntry } from "../actions";

export type WaitlistRow = { id: number; email: string; source: string | null; created_at: string };

export function WaitlistTable({ rows, total, canWrite }: { rows: WaitlistRow[]; total: number; canWrite: boolean }) {
  const [pending, start] = useTransition();
  const exportCsv = () => {
    const csv = ["email,source,signed_up", ...rows.map((r) => `${r.email},${r.source ?? ""},${r.created_at}`)].join("\n");
    const a = document.createElement("a");
    a.href = URL.createObjectURL(new Blob([csv], { type: "text/csv" }));
    a.download = "onn-player-waitlist.csv";
    a.click();
    URL.revokeObjectURL(a.href);
  };
  if (rows.length === 0) return <EmptyState title="No sign-ups yet" description="E-mails from the coming-soon page appear here." />;
  return (
    <div className="space-y-4">
      <div className="flex flex-wrap items-center justify-between gap-3">
        <p className="text-muted-foreground text-sm">{total} sign-up{total === 1 ? "" : "s"}{total > rows.length ? ` (newest ${rows.length} shown)` : ""}</p>
        <Button variant="outline" size="sm" onClick={exportCsv}>
          <Download className="size-4" /> Export CSV
        </Button>
      </div>
      <div className="panel divide-y">
        {rows.map((r) => (
          <div key={r.id} className="flex items-center gap-4 px-4 py-3">
            <span className="min-w-0 flex-1 truncate font-medium">{r.email}</span>
            <span className="text-muted-foreground hidden text-sm sm:block">{new Date(r.created_at).toLocaleString()}</span>
            <Button
              variant="ghost"
              size="icon"
              aria-label="Delete"
              disabled={!canWrite || pending}
              onClick={() =>
                start(async () => {
                  const res = await deleteWaitlistEntry(r.id);
                  if (!res.ok) toast.error(res.error);
                })
              }
            >
              <Trash2 className="size-4" />
            </Button>
          </div>
        ))}
      </div>
    </div>
  );
}
