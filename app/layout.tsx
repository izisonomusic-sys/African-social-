import type { Metadata, Viewport } from 'next';
import './globals.css';
export const metadata: Metadata = { title: 'African Social — La communauté qui nous rapproche', description: 'Découvre, partage et fais grandir les talents africains.', applicationName: 'African Social', manifest: '/manifest.webmanifest', icons: { icon: '/icon.svg' } };
export const viewport: Viewport = { themeColor: '#080808', width: 'device-width', initialScale: 1 };
export default function RootLayout({ children }: Readonly<{ children: React.ReactNode }>) { return <html lang="fr"><body>{children}</body></html>; }
