/* eslint-disable @next/next/no-img-element */
import Link from "next/link";

import type { Section } from "@/lib/site";

import { Icon } from "./icon";
import { Markdown } from "./markdown";
import { PhoneMockup } from "./mockup";

/** Anchor ids so the admin's nav links (/#features …) land on the block. */
const ANCHOR: Partial<Record<Section["kind"], string>> = {
  features: "features",
  panels: "panels",
  devices: "devices",
  faq: "faq",
  cta: "download",
  steps: "how-it-works",
  showcase: "screens",
  stats: "numbers",
};

function Eyebrow({ text }: { text: string | null }) {
  if (!text) return null;
  return <p className="mb-3 text-xs font-semibold tracking-[0.2em] text-[var(--primary)] uppercase">{text}</p>;
}

function Heading({ s, center = true, as = "h2" }: { s: Section; center?: boolean; as?: "h1" | "h2" }) {
  const H = as;
  return (
    <div className={center ? "mx-auto max-w-2xl text-center" : "max-w-xl"}>
      <Eyebrow text={s.eyebrow} />
      {s.title && (
        <H className={as === "h1" ? "text-4xl leading-[1.05] font-extrabold tracking-tight text-balance sm:text-6xl" : "text-3xl font-bold tracking-tight text-balance sm:text-4xl"}>
          {s.title}
        </H>
      )}
      {s.subtitle && <p className="mt-4 text-base leading-relaxed text-pretty text-[var(--muted)] sm:text-lg">{s.subtitle}</p>}
    </div>
  );
}

function Button({ href, label, primary }: { href: string | null; label: string | null; primary?: boolean }) {
  if (!href || !label) return null;
  return (
    <Link
      href={href}
      className={
        primary
          ? "inline-flex items-center justify-center rounded-xl bg-[var(--primary)] px-6 py-3.5 font-semibold text-white shadow-lg shadow-[var(--primary)]/25 transition hover:brightness-110"
          : "inline-flex items-center justify-center rounded-xl border border-[var(--border)] px-6 py-3.5 font-semibold text-[var(--text)] transition hover:bg-white/5"
      }
    >
      {label}
    </Link>
  );
}

function Hero({ s }: { s: Section }) {
  return (
    <section className="relative overflow-hidden">
      <div className="pointer-events-none absolute inset-x-0 -top-40 -z-10 h-[520px] bg-[radial-gradient(ellipse_at_top,var(--primary)_0%,transparent_60%)] opacity-25" />
      <div className="mx-auto grid max-w-6xl items-center gap-14 px-5 pt-16 pb-20 md:grid-cols-[1.15fr_1fr] md:pt-24 md:pb-28">
        <div>
          <Heading s={s} center={false} as="h1" />
          <div className="mt-8 flex flex-wrap gap-3">
            <Button href={s.cta_href} label={s.cta_label} primary />
            <Button href={s.cta2_href} label={s.cta2_label} />
          </div>
          {s.body && <p className="mt-5 text-sm text-[var(--muted)]">{s.body}</p>}
        </div>
        <PhoneMockup image={s.image_url} alt={s.title ?? "App screenshot"} />
      </div>
    </section>
  );
}

function Cards({ s, columns }: { s: Section; columns: string }) {
  return (
    <section id={ANCHOR[s.kind]} className="scroll-mt-20 px-5 py-20 md:py-24">
      <div className="mx-auto max-w-6xl">
        <Heading s={s} />
        <div className={`mt-12 grid gap-4 ${columns}`}>
          {s.items.map((it, i) => (
            <article key={i} className="group rounded-2xl border border-[var(--border)] bg-[var(--surface)] p-6 transition hover:border-[var(--primary)]/50">
              {it.image ? (
                <img src={it.image} alt="" className="mb-5 aspect-video w-full rounded-xl object-cover" loading="lazy" />
              ) : (
                <div className="mb-5 inline-flex size-11 items-center justify-center rounded-xl bg-[var(--primary)]/12 text-[var(--primary)]">
                  <Icon name={it.icon} className="size-5" />
                </div>
              )}
              {it.title && <h3 className="text-lg font-semibold">{it.title}</h3>}
              {it.text && <p className="mt-2 text-sm leading-relaxed text-[var(--muted)]">{it.text}</p>}
            </article>
          ))}
        </div>
        {(s.cta_label || s.cta2_label) && (
          <div className="mt-10 flex flex-wrap justify-center gap-3">
            <Button href={s.cta_href} label={s.cta_label} primary />
            <Button href={s.cta2_href} label={s.cta2_label} />
          </div>
        )}
      </div>
    </section>
  );
}

function Steps({ s }: { s: Section }) {
  return (
    <section id={ANCHOR.steps} className="scroll-mt-20 px-5 py-20 md:py-24">
      <div className="mx-auto max-w-5xl">
        <Heading s={s} />
        <ol className="mt-12 grid gap-6 md:grid-cols-3">
          {s.items.map((it, i) => (
            <li key={i} className="rounded-2xl border border-[var(--border)] bg-[var(--surface)] p-6">
              <span className="text-4xl font-extrabold text-[var(--primary)]">{i + 1}</span>
              {it.title && <h3 className="mt-3 text-lg font-semibold">{it.title}</h3>}
              {it.text && <p className="mt-2 text-sm leading-relaxed text-[var(--muted)]">{it.text}</p>}
            </li>
          ))}
        </ol>
      </div>
    </section>
  );
}

function Stats({ s }: { s: Section }) {
  return (
    <section id={ANCHOR.stats} className="px-5 py-16">
      <div className="mx-auto max-w-5xl">
        <Heading s={s} />
        <dl className="mt-10 grid grid-cols-2 gap-4 md:grid-cols-4">
          {s.items.map((it, i) => (
            <div key={i} className="rounded-2xl border border-[var(--border)] bg-[var(--surface)] p-6 text-center">
              <dt className="text-sm text-[var(--muted)]">{it.title}</dt>
              <dd className="mt-2 text-3xl font-extrabold">{it.value ?? it.text}</dd>
            </div>
          ))}
        </dl>
      </div>
    </section>
  );
}

function Showcase({ s }: { s: Section }) {
  const shots = s.items.filter((i) => i.image);
  return (
    <section id={ANCHOR.showcase} className="scroll-mt-20 px-5 py-20 md:py-24">
      <div className="mx-auto max-w-6xl">
        <Heading s={s} />
        {s.image_url && <img src={s.image_url} alt={s.title ?? ""} className="mx-auto mt-12 w-full max-w-5xl rounded-2xl border border-[var(--border)]" loading="lazy" />}
        {shots.length > 0 && (
          <div className="mt-14 flex snap-x snap-mandatory gap-6 overflow-x-auto pb-6 md:justify-center md:overflow-visible">
            {shots.map((it, i) => (
              <figure key={i} className={`w-56 shrink-0 snap-center sm:w-64 ${i % 2 === 1 ? "md:translate-y-8" : ""}`}>
                <div className="rounded-[2.2rem] border border-white/10 bg-[#0b0b0b] p-2 shadow-2xl shadow-black/60">
                  <img src={it.image} alt={it.title ?? ""} className="aspect-[9/19.5] w-full rounded-[1.8rem] object-cover object-top" loading="lazy" />
                </div>
                {it.title && <figcaption className="mt-4 text-center text-sm font-medium text-[var(--muted)]">{it.title}</figcaption>}
              </figure>
            ))}
          </div>
        )}
      </div>
    </section>
  );
}

function Faq({ s }: { s: Section }) {
  return (
    <section id={ANCHOR.faq} className="scroll-mt-20 px-5 py-20 md:py-24">
      <div className="mx-auto max-w-3xl">
        <Heading s={s} />
        <div className="mt-10 divide-y divide-[var(--border)] rounded-2xl border border-[var(--border)] bg-[var(--surface)]">
          {s.items.map((it, i) => (
            <details key={i} className="group px-6 py-5">
              <summary className="flex cursor-pointer list-none items-center justify-between gap-4 font-semibold">
                {it.title}
                <span className="text-[var(--primary)] transition group-open:rotate-45" aria-hidden="true">+</span>
              </summary>
              {it.text && <p className="mt-3 text-sm leading-relaxed text-[var(--muted)]">{it.text}</p>}
            </details>
          ))}
        </div>
      </div>
    </section>
  );
}

function Cta({ s }: { s: Section }) {
  return (
    <section id={ANCHOR.cta} className="scroll-mt-20 px-5 py-20 md:py-24">
      <div className="relative mx-auto max-w-5xl overflow-hidden rounded-3xl border border-[var(--border)] bg-gradient-to-br from-[var(--primary)]/30 via-[var(--surface)] to-[var(--surface)] px-6 py-16 text-center">
        <Heading s={s} />
        <div className="mt-8 flex flex-wrap justify-center gap-3">
          <Button href={s.cta_href} label={s.cta_label} primary />
          <Button href={s.cta2_href} label={s.cta2_label} />
        </div>
      </div>
    </section>
  );
}

function Text({ s }: { s: Section }) {
  return (
    <section className="px-5 py-16">
      <div className="mx-auto max-w-3xl">
        <Heading s={s} center={false} />
        {s.body && (
          <div className="mt-6">
            <Markdown>{s.body}</Markdown>
          </div>
        )}
      </div>
    </section>
  );
}

/** Renders the admin's blocks in the admin's order. */
export function Sections({ sections }: { sections: Section[] }) {
  return (
    <>
      {sections.map((s) => {
        switch (s.kind) {
          case "hero":
            return <Hero key={s.id} s={s} />;
          case "features":
            return <Cards key={s.id} s={s} columns="sm:grid-cols-2 lg:grid-cols-3" />;
          case "panels":
            return <Cards key={s.id} s={s} columns="md:grid-cols-3" />;
          case "devices":
            return <Cards key={s.id} s={s} columns="sm:grid-cols-2 max-w-3xl mx-auto" />;
          case "steps":
            return <Steps key={s.id} s={s} />;
          case "stats":
            return <Stats key={s.id} s={s} />;
          case "showcase":
            return <Showcase key={s.id} s={s} />;
          case "faq":
            return <Faq key={s.id} s={s} />;
          case "cta":
            return <Cta key={s.id} s={s} />;
          case "text":
            return <Text key={s.id} s={s} />;
          default:
            return null;
        }
      })}
    </>
  );
}
