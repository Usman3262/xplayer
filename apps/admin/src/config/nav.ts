import {
  Activity,
  BarChart3,
  Bell,
  Clapperboard,
  CreditCard,
  Flag,
  Gauge,
  History,
  Image as ImageIcon,
  KeyRound,
  LayoutDashboard,
  LayoutTemplate,
  LifeBuoy,
  ListOrdered,
  Megaphone,
  Monitor,
  Palette,
  ScrollText,
  Settings,
  ShieldCheck,
  Smartphone,
  Trophy,
  Tv,
  Users,
  type LucideIcon,
  Brush,
  Download,
  FileText,
  Globe,
  Mail,
  Rows3,
} from "lucide-react";

/**
 * Every admin module, grouped. One place to add a module:
 * add it here with its permission; `ready: false` shows it greyed with "Soon".
 * Items the admin lacks permission for are hidden (the server checks again).
 */
export type NavItem = {
  title: string;
  href: string;
  icon: LucideIcon;
  permission: string;
  ready: boolean;
};

export type NavGroup = { label: string; items: NavItem[] };

export const NAV: NavGroup[] = [
  {
    label: "Overview",
    items: [
      { title: "Dashboard", href: "/", icon: LayoutDashboard, permission: "dashboard.read", ready: true },
      { title: "Analytics", href: "/analytics", icon: BarChart3, permission: "analytics.read", ready: true },
    ],
  },
  {
    label: "App customization",
    items: [
      { title: "Branding & theme", href: "/customization/theme", icon: Palette, permission: "customization.read", ready: true },
      { title: "Home builder", href: "/customization/home", icon: LayoutTemplate, permission: "customization.read", ready: true },
      { title: "Banners", href: "/customization/banners", icon: ImageIcon, permission: "customization.read", ready: true },
      { title: "Top 10", href: "/customization/top10", icon: ListOrdered, permission: "customization.read", ready: true },
      { title: "Feature flags", href: "/customization/flags", icon: Flag, permission: "customization.read", ready: true },
      { title: "Login & panels", href: "/customization/access", icon: KeyRound, permission: "customization.read", ready: true },
      { title: "Versions & maintenance", href: "/customization/versions", icon: Smartphone, permission: "customization.read", ready: true },
      { title: "Publish history", href: "/customization/history", icon: History, permission: "customization.read", ready: true },
    ],
  },
  {
    label: "Website",
    items: [
      { title: "Website status", href: "/website", icon: Globe, permission: "website.read", ready: true },
      { title: "Brand, menu & SEO", href: "/website/brand", icon: Brush, permission: "website.read", ready: true },
      { title: "Home page blocks", href: "/website/sections", icon: Rows3, permission: "website.read", ready: true },
      { title: "Website pages", href: "/website/pages", icon: FileText, permission: "website.read", ready: true },
      { title: "App downloads", href: "/website/downloads", icon: Download, permission: "website.read", ready: true },
      { title: "Waitlist", href: "/website/waitlist", icon: Mail, permission: "website.read", ready: true },
    ],
  },
  {
    label: "Content",
    items: [
      { title: "Catalog", href: "/catalog", icon: Clapperboard, permission: "catalog.read", ready: false },
      { title: "Live channels", href: "/channels", icon: Tv, permission: "catalog.read", ready: false },
      { title: "Sports", href: "/sports", icon: Trophy, permission: "sports.read", ready: true },
      { title: "Providers", href: "/providers", icon: Activity, permission: "providers.read", ready: true },
    ],
  },
  {
    label: "People",
    items: [
      { title: "Users", href: "/users", icon: Users, permission: "users.read", ready: true },
      { title: "Devices", href: "/devices", icon: Monitor, permission: "devices.read", ready: true },
      { title: "Support", href: "/support", icon: LifeBuoy, permission: "support.read", ready: true },
    ],
  },
  {
    label: "Business",
    items: [
      { title: "Subscriptions", href: "/subscriptions", icon: CreditCard, permission: "subscriptions.read", ready: true },
      { title: "Ads & promotions", href: "/ads", icon: Megaphone, permission: "ads.read", ready: true },
      { title: "Notifications", href: "/notifications", icon: Bell, permission: "notifications.read", ready: true },
    ],
  },
  {
    label: "System",
    items: [
      { title: "Admins & roles", href: "/admins", icon: ShieldCheck, permission: "admins.read", ready: true },
      { title: "Audit log", href: "/audit", icon: ScrollText, permission: "audit.read", ready: true },
      { title: "Settings", href: "/settings", icon: Settings, permission: "settings.read", ready: true },
      { title: "Health", href: "/health", icon: Gauge, permission: "settings.read", ready: true },
    ],
  },
];

/** Groups/items visible for a set of permissions. */
export function navFor(permissions: ReadonlySet<string>): NavGroup[] {
  return NAV.map((g) => ({ ...g, items: g.items.filter((i) => permissions.has(i.permission)) })).filter(
    (g) => g.items.length > 0,
  );
}

/** Title for a path (breadcrumb / page header). */
export function navTitle(pathname: string): string {
  for (const g of NAV) {
    for (const i of g.items) {
      if (i.href === pathname) return i.title;
    }
  }
  return "";
}
