"use client";

import { Menu, X } from "lucide-react";
import Link from "next/link";
import { useState } from "react";

import type { Link as NavLink } from "@/lib/site";

export function MobileNav({ links }: { links: NavLink[] }) {
  const [open, setOpen] = useState(false);
  return (
    <div className="md:hidden">
      <button
        type="button"
        aria-label={open ? "Close menu" : "Open menu"}
        aria-expanded={open}
        onClick={() => setOpen((o) => !o)}
        className="rounded-lg p-2 text-[var(--text)]"
      >
        {open ? <X className="size-6" /> : <Menu className="size-6" />}
      </button>
      {open && (
        <div className="absolute inset-x-0 top-16 border-b border-[var(--border)] bg-[var(--background)] px-5 pb-6">
          <nav aria-label="Mobile" className="flex flex-col gap-1 pt-2">
            {links.map((l) => (
              <Link key={l.href + l.label} href={l.href} onClick={() => setOpen(false)} className="rounded-lg px-3 py-3 text-base text-[var(--text)]">
                {l.label}
              </Link>
            ))}
            <Link href="/download" onClick={() => setOpen(false)} className="mt-2 rounded-lg bg-[var(--primary)] px-3 py-3 text-center font-semibold text-white">
              Get the app
            </Link>
          </nav>
        </div>
      )}
    </div>
  );
}
