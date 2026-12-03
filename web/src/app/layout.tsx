import type { Metadata, Viewport } from "next";
import "./globals.css";
import { BRAND } from "@/lib/brand";
import en from "@/lib/messages/en.json";

export const metadata: Metadata = {
  title: BRAND.name,
  description: en["brand.description"], // 검색 결과 · 링크 미리보기는 서버에서 만들어 영어로 둡니다
};

// viewport-fit=cover: 폰의 반투명 상단·하단 막대 아래까지 그리고, 여백은 globals.css 의 safe-area 로 둡니다.
export const viewport: Viewport = { themeColor: "#24282A", viewportFit: "cover" };

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    // 고른 언어(lang · dir)는 브라우저에서 page.tsx 가 바꿉니다. 서버에서 그린 첫 화면은 영어입니다.
    <html lang="en">
      <head>
        {/* 글꼴. 불러오지 못하면 globals.css 의 시스템 글꼴로 대체됩니다. */}
        <link rel="preconnect" href="https://fonts.googleapis.com" />
        <link rel="preconnect" href="https://fonts.gstatic.com" crossOrigin="" />
        {/* App Router 에서는 layout 이 모든 화면에 들어가므로 이 경고(pages 용)는 해당하지 않습니다. */}
        {/* eslint-disable-next-line @next/next/no-page-custom-font */}
        <link
          rel="stylesheet"
          href="https://fonts.googleapis.com/css2?family=Archivo:wdth,wght@75..100,400..900&family=Gothic+A1:wght@500;800&display=swap"
        />
      </head>
      <body className="min-h-screen antialiased">{children}</body>
    </html>
  );
}
