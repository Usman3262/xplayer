import type { Metadata } from "next";
import { notFound } from "next/navigation";

import { Markdown } from "@/components/markdown";
import { Shell } from "@/components/shell";
import { ALWAYS_OPEN, getPage, getPages } from "@/lib/site";

export async function generateStaticParams() {
  const pages = await getPages();
  // Cache Components needs at least one param; "privacy" always exists.
  return pages.length ? pages.map((p) => ({ slug: p.slug })) : [{ slug: "privacy" }];
}

export async function generateMetadata({ params }: PageProps<"/[slug]">): Promise<Metadata> {
  const { slug } = await params;
  const page = await getPage(slug);
  if (!page) return {};
  return {
    title: page.seo_title ?? page.title,
    description: page.seo_description ?? undefined,
    alternates: { canonical: `/${page.slug}` },
    openGraph: { title: page.seo_title ?? page.title, description: page.seo_description ?? undefined, url: `/${page.slug}` },
  };
}

export default async function TextPage({ params }: PageProps<"/[slug]">) {
  const { slug } = await params;
  const page = await getPage(slug);
  if (!page) notFound();
  return (
    <Shell alwaysOpen={ALWAYS_OPEN.has(page.slug)}>
      <article className="mx-auto max-w-3xl px-5 py-16">
        <h1 className="text-4xl font-extrabold tracking-tight">{page.title}</h1>
        <div className="mt-8">
          <Markdown>{page.body}</Markdown>
        </div>
      </article>
    </Shell>
  );
}
