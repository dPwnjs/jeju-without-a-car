// 한국어 이름 옆에 붙이는 읽는 법. 단어 중간에서 줄이 바뀌지 않게 단어마다 묶습니다.
export function Say({ text, className = "" }: { text: string; className?: string }) {
  if (!text) return null;
  const words = text.split(" ");
  return (
    <span className={`ml-1 text-[13px] font-medium ${className}`} title="How to say it">
      (
      {words.map((w, i) => (
        <span key={i} className="whitespace-nowrap">
          {w}
          {i < words.length - 1 ? " " : ""}
        </span>
      ))}
      )
    </span>
  );
}
