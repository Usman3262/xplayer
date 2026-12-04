import { Suspense } from "react";

import { AuthShell } from "@/components/layout/auth-shell";

import { LoginForm } from "./login-form";

export const metadata = { title: "Sign in" };

export default function LoginPage() {
  return (
    <AuthShell title="Admin sign in" description="Use your admin account.">
      {/* useSearchParams (the ?next= target) needs a Suspense boundary. */}
      <Suspense fallback={<div className="h-48" />}>
        <LoginForm />
      </Suspense>
    </AuthShell>
  );
}
