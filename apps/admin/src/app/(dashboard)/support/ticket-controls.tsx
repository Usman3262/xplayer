"use client";

import { useState, useTransition } from "react";
import { toast } from "sonner";

import { Button } from "@/components/ui/button";
import { Dialog, DialogContent, DialogDescription, DialogFooter, DialogHeader, DialogTitle } from "@/components/ui/dialog";
import { Textarea } from "@/components/ui/textarea";

import { replySupportTicket, setSupportStatus } from "./actions";

export type TicketRow = {
  id: string;
  created_at: string;
  contact: string;
  message: string;
  kind: string;
  status: string;
  platform: string | null;
  app_version: string | null;
  device_id: string | null;
  device_model: string | null;
  panel_type: string | null;
  item_id: string | null;
  item_kind: string | null;
  item_title: string | null;
  log_lines: string[];
  replies: { id: string; created_at: string; body: string }[];
};

export function TicketDialog({ ticket, canWrite }: { ticket: TicketRow; canWrite: boolean }) {
  const [open, setOpen] = useState(false);
  const [body, setBody] = useState("");
  const [pending, start] = useTransition();

  return (
    <>
      <Button variant="ghost" className="rounded-full" onClick={() => setOpen(true)}>
        Open
      </Button>
      <Dialog open={open} onOpenChange={setOpen}>
        <DialogContent className="max-h-[85vh] overflow-y-auto sm:max-w-lg">
          <DialogHeader>
            <DialogTitle>{ticket.kind === "title_report" ? "Title report" : "Help request"}</DialogTitle>
            <DialogDescription>
              {ticket.contact}
              {ticket.platform ? ` · ${ticket.platform}` : ""}
              {ticket.app_version ? ` · ${ticket.app_version}` : ""}
            </DialogDescription>
          </DialogHeader>
          <div className="space-y-3 text-sm">
            {ticket.item_title ? (
              <p>
                Title: {ticket.item_title}
                {ticket.item_kind ? ` (${ticket.item_kind})` : ""}
              </p>
            ) : null}
            <p className="whitespace-pre-wrap">{ticket.message}</p>
            {ticket.log_lines?.length ? (
              <pre className="bg-secondary max-h-40 overflow-auto rounded-xl p-3 text-xs whitespace-pre-wrap">{ticket.log_lines.join("\n")}</pre>
            ) : null}
            {ticket.replies?.length ? (
              <ul className="space-y-2">
                {ticket.replies.map((r) => (
                  <li key={r.id} className="bg-secondary rounded-xl p-3">
                    {r.body}
                  </li>
                ))}
              </ul>
            ) : null}
            {canWrite ? <Textarea value={body} onChange={(e) => setBody(e.target.value)} placeholder="Reply" maxLength={2000} /> : null}
          </div>
          {canWrite ? (
            <DialogFooter className="gap-2">
              {ticket.status !== "closed" ? (
                <Button
                  variant="ghost"
                  disabled={pending}
                  onClick={() =>
                    start(async () => {
                      const r = await setSupportStatus({ id: ticket.id, status: "closed" });
                      if (!r.ok) toast.error(r.error);
                      else {
                        toast.success("Closed");
                        setOpen(false);
                      }
                    })
                  }
                >
                  Close ticket
                </Button>
              ) : (
                <Button
                  variant="ghost"
                  disabled={pending}
                  onClick={() =>
                    start(async () => {
                      const r = await setSupportStatus({ id: ticket.id, status: "open" });
                      if (!r.ok) toast.error(r.error);
                      else toast.success("Reopened");
                    })
                  }
                >
                  Reopen
                </Button>
              )}
              <Button
                disabled={pending || !body.trim()}
                onClick={() =>
                  start(async () => {
                    const r = await replySupportTicket({ id: ticket.id, body });
                    if (!r.ok) toast.error(r.error);
                    else {
                      toast.success("Reply saved");
                      setBody("");
                      setOpen(false);
                    }
                  })
                }
              >
                Save reply
              </Button>
            </DialogFooter>
          ) : null}
        </DialogContent>
      </Dialog>
    </>
  );
}
