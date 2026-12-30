import { JsonLd } from "@/components/json-ld";
import { Sections } from "@/components/sections";
import { Shell } from "@/components/shell";
import { getDownloads, getSections, getSettings, siteUrl } from "@/lib/site";

export default async function HomePage() {
  const [settings, sections, downloads] = await Promise.all([getSettings(), getSections("home"), getDownloads()]);
  const faq = sections.find((s) => s.kind === "faq");
  const android = downloads.find((d) => d.platform === "android");
  return (
    <Shell>
      <Sections sections={sections} />
      <JsonLd
        data={{
          "@context": "https://schema.org",
          "@graph": [
            { "@type": "Organization", name: settings.site_name, url: siteUrl(), ...(settings.logo_url ? { logo: settings.logo_url } : {}) },
            {
              "@type": "SoftwareApplication",
              name: settings.site_name,
              operatingSystem: "Android",
              applicationCategory: "MultimediaApplication",
              description: settings.seo?.description ?? settings.tagline,
              offers: { "@type": "Offer", price: "0", priceCurrency: "USD" },
              ...(android?.version ? { softwareVersion: android.version } : {}),
              ...(android?.file_url || android?.store_url ? { downloadUrl: android.store_url ?? android.file_url } : {}),
            },
            ...(faq && faq.items.length
              ? [
                  {
                    "@type": "FAQPage",
                    mainEntity: faq.items
                      .filter((i) => i.title && i.text)
                      .map((i) => ({ "@type": "Question", name: i.title, acceptedAnswer: { "@type": "Answer", text: i.text } })),
                  },
                ]
              : []),
          ],
        }}
      />
    </Shell>
  );
}
