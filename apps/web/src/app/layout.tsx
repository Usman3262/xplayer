import type { Metadata, Viewport } from "next";
import { Inter } from "next/font/google";
import type { CSSProperties, ReactNode } from "react";

import { getSettings, siteUrl } from "@/lib/site";

import "./globals.css";

const inter = Inter({ subsets: ["latin"], variable: "--font-inter", display: "swap" });

export async function generateMetadata(): Promise<Metadata> {
  const s = await getSettings();
  const title = s.seo?.title || `${s.site_name} – ${s.tagline ?? "IPTV player"}`;
  const description = s.seo?.description || s.tagline || undefined;
  return {
    metadataBase: new URL(siteUrl()),
    title: { default: title, template: `%s – ${s.site_name}` },
    description,
    keywords: s.seo?.keywords,
    applicationName: s.site_name,
    alternates: { canonical: "/" },
    openGraph: {
      type: "website",
      siteName: s.site_name,
      title,
      description,
      url: "/",
      locale: "en_US",
      ...(s.og_image_url ? { images: [{ url: s.og_image_url, width: 1200, height: 630 }] } : {}),
    },
    twitter: { card: "summary_large_image", title, description, ...(s.og_image_url ? { images: [s.og_image_url] } : {}) },
    robots: s.status === "live" ? { index: true, follow: true } : { index: false, follow: true },
    ...(s.favicon_url ? { icons: { icon: s.favicon_url, apple: s.favicon_url } } : {}),
    formatDetection: { telephone: false },
  };
}

export const viewport: Viewport = { themeColor: "#000000", colorScheme: "dark" };

export default async function RootLayout({ children }: { children: ReactNode }) {
  const s = await getSettings();
  // Admin theme colours → CSS variables (only valid hex values are applied).
  const vars = Object.fromEntries(
    Object.entries(s.theme ?? {})
      .filter(([, v]) => typeof v === "string" && /^#[0-9a-fA-F]{6}$/.test(v))
      .map(([k, v]) => [`--${k}`, v]),
  ) as CSSProperties;
  return (
    <html lang="en" className={inter.variable} style={vars}>
      <body className="min-h-dvh">{children}</body>
    </html>
  );
}
