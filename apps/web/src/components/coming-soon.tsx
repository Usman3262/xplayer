import type { SiteSettings } from "@/lib/site";

import { Countdown } from "./countdown";
import { Logo } from "./logo";
import { WaitlistForm } from "./waitlist-form";

/** Full-page "coming soon" / "maintenance" (admin → Website → Status). */
export function ComingSoon({ settings }: { settings: SiteSettings }) {
  const cs = settings.coming_soon ?? {};
  const maintenance = settings.status === "maintenance";
  const title = maintenance ? "We'll be right back" : cs.title || "Coming soon";
  const text = maintenance ? "The website is getting an update. Please check back shortly." : cs.text;
  return (
    <main className="relative flex min-h-dvh flex-col items-center justify-center gap-8 overflow-hidden px-5 py-16 text-center">
      <div className="pointer-events-none absolute inset-x-0 bottom-0 -z-10 h-2/3 bg-gradient-to-t from-[var(--primary)]/30 to-transparent" />
      <Logo name={settings.site_name} logoUrl={settings.logo_url} />
      <div className="max-w-xl space-y-4">
        <h1 className="text-4xl font-extrabold tracking-tight text-balance sm:text-5xl">{title}</h1>
        {text && <p className="text-lg text-pretty text-[var(--muted)]">{text}</p>}
      </div>
      {!maintenance && cs.show_countdown && cs.launch_at && <Countdown to={cs.launch_at} />}
      {!maintenance && cs.show_waitlist !== false && <WaitlistForm />}
    </main>
  );
}
