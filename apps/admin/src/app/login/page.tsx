import Image from "next/image";
import { Suspense } from "react";

import { LoginForm } from "./login-form";

export const metadata = { title: "Sign in" };

export default function LoginPage() {
  return (
    <main className="relative flex flex-1 items-center justify-center overflow-hidden p-6">
      {/* One soft violet → amber glow behind the card; nothing else moves. */}
      <div
        aria-hidden
        className="bg-brand-gradient pointer-events-none absolute top-1/2 left-1/2 size-[520px] -translate-x-1/2 -translate-y-1/2 rounded-full opacity-[0.14] blur-[120px]"
      />
      <div className="page-enter bg-card relative w-full max-w-[400px] rounded-[32px] p-8 ring-1 ring-white/[0.06] shadow-[0_40px_120px_-40px_rgba(0,0,0,0.8)]">
        <span className="flex size-12 items-center justify-center rounded-2xl bg-black ring-1 ring-white/10">
          <Image src="/brand/mark.png" alt="" width={26} height={26} priority />
        </span>
        <h1 className="mt-6 text-2xl font-semibold tracking-tight">Admin sign in</h1>
        <p className="text-muted-foreground mt-1.5 text-sm">Use your admin account.</p>
        <div className="mt-7">
          {/* useSearchParams (the ?next= target) needs a Suspense boundary. */}
          <Suspense fallback={<div className="h-48" />}>
            <LoginForm />
          </Suspense>
        </div>
      </div>
    </main>
  );
}
