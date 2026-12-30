"use client";

import { useActionState } from "react";

import { joinWaitlist, type WaitlistState } from "@/app/actions";

export function WaitlistForm() {
  const [state, action, pending] = useActionState<WaitlistState, FormData>(joinWaitlist, null);
  if (state?.ok) return <p className="rounded-xl border border-[var(--border)] bg-[var(--surface)] px-5 py-4 text-sm">{state.message}</p>;
  return (
    <form action={action} className="flex w-full max-w-md flex-col gap-3 sm:flex-row">
      <label htmlFor="email" className="sr-only">E-mail</label>
      <input
        id="email"
        name="email"
        type="email"
        required
        autoComplete="email"
        placeholder="you@example.com"
        className="h-12 flex-1 rounded-xl border border-[var(--border)] bg-[var(--surface)] px-4 text-[var(--text)] outline-none placeholder:text-[var(--muted)] focus:border-[var(--primary)]"
      />
      <input name="company" tabIndex={-1} autoComplete="off" className="hidden" aria-hidden="true" />
      <button type="submit" disabled={pending} className="h-12 rounded-xl bg-[var(--primary)] px-6 font-semibold text-white transition hover:brightness-110 disabled:opacity-60">
        {pending ? "Saving…" : "Notify me"}
      </button>
      {state && !state.ok && <p className="text-sm text-red-400 sm:basis-full">{state.message}</p>}
    </form>
  );
}
