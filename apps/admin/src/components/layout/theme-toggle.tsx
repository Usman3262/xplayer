"use client";

import { Monitor, Moon, Sun } from "lucide-react";
import { useTheme } from "next-themes";
import { useSyncExternalStore } from "react";

import { cn } from "@/lib/utils";

const OPTIONS = [
  { key: "light", label: "Light", icon: Sun },
  { key: "dark", label: "Dark", icon: Moon },
  { key: "system", label: "System", icon: Monitor },
] as const;

/** True only after hydration (the saved theme is unknown on the server). */
const useMounted = () =>
  useSyncExternalStore(
    () => () => {},
    () => true,
    () => false,
  );

/**
 * Light / dark / system for the admin panel itself (saved in this browser).
 * The switch cross-fades with the View Transitions API where available.
 */
export function ThemeToggle() {
  const { theme, setTheme } = useTheme();
  const mounted = useMounted();
  const current = mounted ? theme : undefined;

  const pick = (key: string) => {
    if (key === theme) return;
    const doc = document as Document & { startViewTransition?: (cb: () => void) => unknown };
    const reduce = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
    if (doc.startViewTransition && !reduce) doc.startViewTransition(() => setTheme(key));
    else setTheme(key);
  };

  return (
    <div role="radiogroup" aria-label="Theme" className="bg-card ring-ov/[0.05] flex h-12 items-center gap-1 rounded-2xl p-1.5 ring-1">
      {OPTIONS.map(({ key, label, icon: Icon }) => {
        const active = current === key;
        return (
          <button
            key={key}
            type="button"
            role="radio"
            aria-checked={active}
            aria-label={label}
            title={label}
            onClick={() => pick(key)}
            className={cn(
              "flex size-9 items-center justify-center rounded-xl transition-colors duration-(--m-out) ease-(--ease) hover:duration-(--m-in)",
              active ? "bg-lavender text-(--brand-lavender-ink)" : "text-muted-foreground hover:text-foreground hover:bg-ov/[0.05]",
            )}
          >
            <Icon className="size-[18px]" />
          </button>
        );
      })}
    </div>
  );
}
