import { Download, ExternalLink, Monitor, ShieldCheck, Smartphone } from "lucide-react";
import type { Metadata } from "next";

import { JsonLd } from "@/components/json-ld";
import { Shell } from "@/components/shell";
import { type AppDownload, formatBytes, getDownloads, getSettings, siteUrl } from "@/lib/site";

export async function generateMetadata(): Promise<Metadata> {
  const s = await getSettings();
  const description = `Download ${s.site_name} for Android phones and Android TV. Free IPTV player for your own Xtream, M3U or Stalker/MAC service.`;
  return {
    title: "Download",
    description,
    alternates: { canonical: "/download" },
    openGraph: { title: `Download ${s.site_name}`, description, url: "/download" },
  };
}

const PLATFORM: Record<AppDownload["platform"], string> = {
  android: "Android phone",
  android_tv: "Android TV",
  ios: "iPhone & iPad",
  windows: "Windows",
  macos: "Mac",
  web: "Web",
};

function DownloadCard({ d }: { d: AppDownload }) {
  const Icon = d.platform === "android" || d.platform === "ios" ? Smartphone : Monitor;
  const size = formatBytes(d.size_bytes);
  return (
    <article className={`rounded-2xl border bg-[var(--surface)] p-6 ${d.is_primary ? "border-[var(--primary)]/60" : "border-[var(--border)]"}`}>
      <div className="flex items-start gap-4">
        <div className="inline-flex size-12 shrink-0 items-center justify-center rounded-xl bg-[var(--primary)]/12 text-[var(--primary)]">
          <Icon className="size-6" aria-hidden="true" />
        </div>
        <div className="min-w-0 flex-1">
          <h2 className="text-lg font-semibold">{d.label}</h2>
          <p className="mt-1 text-sm text-[var(--muted)]">
            {[PLATFORM[d.platform], d.version && `Version ${d.version}`, size, d.min_os].filter(Boolean).join(" · ")}
          </p>
        </div>
      </div>
      <div className="mt-6 flex flex-wrap gap-3">
        {d.file_url && (
          <a href={d.file_url} className="inline-flex items-center gap-2 rounded-xl bg-[var(--primary)] px-5 py-3 font-semibold text-white transition hover:brightness-110" download>
            <Download className="size-4" aria-hidden="true" /> Download{d.file_url.endsWith(".apk") ? " APK" : ""}
          </a>
        )}
        {d.store_url && (
          <a href={d.store_url} rel="noopener noreferrer" target="_blank" className="inline-flex items-center gap-2 rounded-xl border border-[var(--border)] px-5 py-3 font-semibold transition hover:bg-white/5">
            <ExternalLink className="size-4" aria-hidden="true" /> Open store
          </a>
        )}
      </div>
      {d.release_notes && <p className="mt-5 text-sm leading-relaxed whitespace-pre-line text-[var(--muted)]">{d.release_notes}</p>}
      {d.sha256 && (
        <p className="mt-4 flex items-start gap-2 text-xs break-all text-[var(--muted)]">
          <ShieldCheck className="mt-0.5 size-3.5 shrink-0" aria-hidden="true" /> SHA-256: {d.sha256}
        </p>
      )}
    </article>
  );
}

export default async function DownloadPage() {
  const [settings, downloads] = await Promise.all([getSettings(), getDownloads()]);
  return (
    <Shell>
      <section className="relative overflow-hidden px-5 pt-16 pb-24">
        <div className="pointer-events-none absolute inset-x-0 -top-40 -z-10 h-[420px] bg-[radial-gradient(ellipse_at_top,var(--primary)_0%,transparent_60%)] opacity-20" />
        <div className="mx-auto max-w-3xl text-center">
          <p className="mb-3 text-xs font-semibold tracking-[0.2em] text-[var(--primary)] uppercase">Download</p>
          <h1 className="text-4xl font-extrabold tracking-tight sm:text-5xl">Get {settings.site_name}</h1>
          <p className="mt-4 text-lg text-[var(--muted)]">Free. Add your own IPTV service after installing.</p>
        </div>
        <div className="mx-auto mt-12 grid max-w-4xl gap-5 md:grid-cols-2">
          {downloads.length === 0 ? (
            <p className="rounded-2xl border border-[var(--border)] bg-[var(--surface)] p-6 text-center text-[var(--muted)] md:col-span-2">
              Downloads will be available here soon.
            </p>
          ) : (
            downloads.map((d) => <DownloadCard key={d.id} d={d} />)
          )}
        </div>
        {settings.downloader?.enabled && settings.downloader.code && (
          <div id="tv" className="mx-auto mt-10 max-w-4xl scroll-mt-20 overflow-hidden rounded-2xl border border-[var(--primary)]/50 bg-gradient-to-br from-[var(--primary)]/20 to-[var(--surface)] p-6 md:p-8">
            <div className="flex flex-col gap-6 md:flex-row md:items-center md:justify-between">
              <div className="max-w-lg">
                <p className="text-xs font-semibold tracking-[0.2em] text-[var(--primary)] uppercase">Fire TV · Android TV</p>
                <h2 className="mt-2 text-2xl font-bold">Install on your TV with Downloader</h2>
                <ol className="mt-4 list-decimal space-y-1.5 pl-5 text-sm text-[var(--muted)]">
                  <li>Install the free <strong className="text-[var(--text)]">Downloader</strong> app (by AFTVnews) from your TV&apos;s app store.</li>
                  <li>Open it and type the code on the right.</li>
                  <li>Download and install {settings.site_name} when the page opens.</li>
                </ol>
              </div>
              <div className="text-center">
                <p className="text-xs tracking-wide text-[var(--muted)] uppercase">Downloader code</p>
                <p className="mt-1 font-mono text-5xl font-extrabold tracking-[0.12em] text-[var(--text)] tabular-nums">{settings.downloader.code}</p>
                {settings.downloader.url && <p className="mt-2 text-xs text-[var(--muted)]">{settings.downloader.url.replace(/^https?:\/\//, "")}</p>}
              </div>
            </div>
          </div>
        )}
        {downloads.some((d) => d.file_url?.endsWith(".apk")) && (
          <div className="mx-auto mt-10 max-w-3xl rounded-2xl border border-[var(--border)] bg-[var(--surface)] p-6 text-sm leading-relaxed text-[var(--muted)]">
            <h2 className="mb-2 font-semibold text-[var(--text)]">Installing the APK</h2>
            <ol className="list-decimal space-y-1 pl-5">
              <li>Download the APK on your phone or TV box.</li>
              <li>Open it, and allow installs from this source when Android asks.</li>
              <li>Open {settings.site_name}, choose your panel type and sign in with your provider details.</li>
            </ol>
          </div>
        )}
      </section>
      {downloads.length > 0 && (
        <JsonLd
          data={{
            "@context": "https://schema.org",
            "@type": "SoftwareApplication",
            name: settings.site_name,
            url: `${siteUrl()}/download`,
            operatingSystem: "Android",
            applicationCategory: "MultimediaApplication",
            offers: { "@type": "Offer", price: "0", priceCurrency: "USD" },
            ...(downloads[0].version ? { softwareVersion: downloads[0].version } : {}),
          }}
        />
      )}
    </Shell>
  );
}
