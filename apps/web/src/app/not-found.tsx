import Link from "next/link";

export default function NotFound() {
  return (
    <main className="flex min-h-dvh flex-col items-center justify-center gap-4 px-5 text-center">
      <p className="text-sm font-semibold tracking-[0.2em] text-[var(--primary)] uppercase">404</p>
      <h1 className="text-3xl font-bold">This page does not exist</h1>
      <Link href="/" className="rounded-xl bg-[var(--primary)] px-5 py-3 font-semibold text-white">Back to home</Link>
    </main>
  );
}
