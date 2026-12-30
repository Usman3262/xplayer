import {
  CheckCircle2, Download, Film, Globe, List, Monitor, Play, Router, Server, Shield, Smartphone, Sparkles, Star, Tv, Users, Zap,
  type LucideIcon,
} from "lucide-react";

/** Icon names the admin can use on cards (unknown names fall back to a check). */
const ICONS: Record<string, LucideIcon> = {
  tv: Tv, film: Film, download: Download, zap: Zap, shield: Shield, users: Users, server: Server, list: List,
  router: Router, smartphone: Smartphone, monitor: Monitor, play: Play, star: Star, globe: Globe, sparkles: Sparkles,
};

export const ICON_NAMES = Object.keys(ICONS);

export function Icon({ name, className }: { name?: string; className?: string }) {
  const C = (name && ICONS[name]) || CheckCircle2;
  return <C className={className} aria-hidden="true" />;
}
