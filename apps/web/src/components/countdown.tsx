"use client";

import { useEffect, useState } from "react";

function parts(ms: number) {
  const s = Math.max(0, Math.floor(ms / 1000));
  return { days: Math.floor(s / 86400), hours: Math.floor((s % 86400) / 3600), minutes: Math.floor((s % 3600) / 60), seconds: s % 60 };
}

export function Countdown({ to }: { to: string }) {
  const target = new Date(to).getTime();
  const [left, setLeft] = useState<number | null>(null);
  useEffect(() => {
    const tick = () => setLeft(target - Date.now());
    tick();
    const t = setInterval(tick, 1000);
    return () => clearInterval(t);
  }, [target]);
  if (left === null || Number.isNaN(target) || left <= 0) return null;
  const p = parts(left);
  return (
    <div className="flex gap-3" role="timer" aria-label="Time until launch">
      {(["days", "hours", "minutes", "seconds"] as const).map((k) => (
        <div key={k} className="w-20 rounded-xl border border-[var(--border)] bg-[var(--surface)] py-3 text-center">
          <div className="text-2xl font-bold tabular-nums">{String(p[k]).padStart(2, "0")}</div>
          <div className="text-[11px] tracking-wide text-[var(--muted)] uppercase">{k}</div>
        </div>
      ))}
    </div>
  );
}
