import Link from "next/link";

import { AuthShell } from "@/components/layout/auth-shell";
import { buttonVariants } from "@/components/ui/button";
import { cn } from "@/lib/utils";

export const metadata = { title: "No access" };

export default function ForbiddenPage() {
  return (
    <AuthShell title="No access" description="Your admin role doesn't include this page. Ask a super admin to change your role.">
      <Link href="/" className={cn(buttonVariants({ size: "lg" }), "w-full")}>
        Back to dashboard
      </Link>
    </AuthShell>
  );
}
