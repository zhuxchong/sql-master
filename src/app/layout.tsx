import type { Metadata } from 'next';
import './globals.css';
import Navbar from '@/components/Navbar';

export const metadata: Metadata = {
  title: 'SQL Master - SQL 实战练习平台',
  description: '200道SQL实战题，从入门到精通',
};

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="zh-CN" className="dark">
      <body className="min-h-screen bg-gray-900 text-gray-200 antialiased">
        <Navbar />
        <main>{children}</main>
      </body>
    </html>
  );
}
