/* eslint-disable @next/next/no-img-element */
/** Admin logo if set, else the Onn mark (power ring + play) and the name. */
export function Logo({ name, logoUrl }: { name: string; logoUrl: string | null }) {
  if (logoUrl) return <img src={logoUrl} alt={name} className="h-8 w-auto" />;
  const [first, ...rest] = name.split(" ");
  return (
    <span className="flex items-center gap-2.5" aria-label={name}>
      <svg viewBox="0 0 1024 1024" className="size-8" aria-hidden="true">
        <path d="M347 226A330 330 0 1 0 677 226" fill="none" stroke="var(--primary)" strokeWidth="104" strokeLinecap="round" />
        <path d="M430 352Q430 318 460 334L690 480Q718 498 690 516L460 662Q430 678 430 644Z" fill="var(--text)" />
      </svg>
      <span className="text-lg font-extrabold tracking-wide uppercase">
        <span className="text-[var(--primary)]">{first}</span>
        {rest.length > 0 && <span className="ml-1.5 font-light">{rest.join(" ")}</span>}
      </span>
    </span>
  );
}
