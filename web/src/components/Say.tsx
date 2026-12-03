"use client";
// 한국어 이름 옆에 붙이는 읽는 법. 단어 중간에서 줄이 바뀌지 않게 단어마다 묶습니다.
// 한국어 화면에서는 필요 없어 뺍니다.
// 읽는 법은 늘 왼쪽→오른쪽 글자라 아랍어 화면에서 괄호가 뒤섞이지 않게 bdi 로 따로 둡니다.
// 여백(ms-1)은 바깥 span 에 둡니다. bdi 에 두면 bdi 자신의 방향(ltr)을 따라 반대쪽에 붙습니다.
import { useT } from "@/hooks/useLanguage";

export function Say({ text, className = "" }: { text: string; className?: string }) {
  const { lang, t } = useT();
  if (!text || lang === "ko") return null;
  const words = text.split(" ");
  return (
    <span className={`ms-1 text-[13px] font-medium ${className}`} title={t("say.title")}>
      <bdi>
        (
        {words.map((w, i) => (
          <span key={i} className="whitespace-nowrap">
            {w}
            {i < words.length - 1 ? " " : ""}
          </span>
        ))}
        )
      </bdi>
    </span>
  );
}
