import { Suspense } from "react";

import { AuthShell } from "@/components/layout/auth-shell";

import { MfaForm } from "./mfa-form";

export const metadata = { title: "Two-factor code" };

export default function MfaPage() {
  return (
    <AuthShell title="Two-factor sign-in" description="Enter the code from your authenticator app.">
      <Suspense fallback={<div className="h-40" />}>
        <MfaForm />
      </Suspense>
    </AuthShell>
  );
}
