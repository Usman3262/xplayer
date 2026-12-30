import Link from "next/link";

import { currentYear, type SitePage, type SiteSettings } from "@/lib/site";

import { Logo } from "./logo";
import { MobileNav } from "./mobile-nav";

export function Announcement({ settings }: { settings: SiteSettings }) {
  const a = settings.announcement;
  if (!a?.enabled || !a.text) return null;
  const inner = <span className="font-medium">{a.text}</span>;
  return (
    <div className="bg-[var(--primary)] px-4 py-2 text-center text-sm text-white">
      {a.href ? <Link href={a.href} className="underline-offset-4 hover:underline">{inner}</Link> : inner}
    </div>
  );
}

export function Header({ settings }: { settings: SiteSettings }) {
  const nav = settings.nav ?? [];
  return (
    <header className="sticky top-0 z-40 border-b border-[var(--border)]/60 bg-[var(--background)]/80 backdrop-blur-md">
      <div className="mx-auto flex h-16 max-w-6xl items-center justify-between px-5">
        <Link href="/" className="shrink-0">
          <Logo name={settings.site_name} logoUrl={settings.logo_url} />
        </Link>
        <nav aria-label="Main" className="hidden items-center gap-7 md:flex">
          {nav.map((l) => (
            <Link key={l.href + l.label} href={l.href} className="text-sm text-[var(--muted)] transition-colors hover:text-[var(--text)]">
              {l.label}
            </Link>
          ))}
          <Link href="/download" className="rounded-lg bg-[var(--primary)] px-4 py-2 text-sm font-semibold text-white transition hover:brightness-110">
            Get the app
          </Link>
        </nav>
        <MobileNav links={nav} />
      </div>
    </header>
  );
}

export async function Footer({ settings, pages }: { settings: SiteSettings; pages: SitePage[] }) {
  const year = await currentYear();
  const links = [
    ...(settings.footer?.links ?? []),
    ...pages.filter((p) => p.in_footer && !(settings.footer?.links ?? []).some((l) => l.href === `/${p.slug}`)).map((p) => ({ label: p.title, href: `/${p.slug}` })),
  ];
  return (
    <footer className="border-t border-[var(--border)] bg-[var(--surface)]">
      <div className="mx-auto max-w-6xl px-5 py-12">
        <div className="flex flex-col gap-8 md:flex-row md:items-start md:justify-between">
          <div className="max-w-md space-y-4">
            <Logo name={settings.site_name} logoUrl={settings.logo_url} />
            {settings.tagline && <p className="text-sm text-[var(--muted)]">{settings.tagline}</p>}
          </div>
          <nav aria-label="Footer" className="flex flex-wrap gap-x-6 gap-y-3">
            {links.map((l) => (
              <Link key={l.href + l.label} href={l.href} className="text-sm text-[var(--muted)] hover:text-[var(--text)]">
                {l.label}
              </Link>
            ))}
            {settings.contact_email && (
              <a href={`mailto:${settings.contact_email}`} className="text-sm text-[var(--muted)] hover:text-[var(--text)]">
                {settings.contact_email}
              </a>
            )}
          </nav>
        </div>
        {settings.socials?.length > 0 && (
          <div className="mt-8 flex flex-wrap gap-4">
            {settings.socials.map((s) => (
              <a key={s.url} href={s.url} rel="noopener noreferrer" target="_blank" className="text-sm text-[var(--muted)] hover:text-[var(--text)]">
                {s.platform}
              </a>
            ))}
          </div>
        )}
        {settings.footer?.disclaimer && <p className="mt-10 max-w-3xl text-xs leading-relaxed text-[var(--muted)]/80">{settings.footer.disclaimer}</p>}
        <p className="mt-4 text-xs text-[var(--muted)]/70">© {year} {settings.site_name}</p>
      </div>
    </footer>
  );
}
