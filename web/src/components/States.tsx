// 불러오는 중 · 오류 상태. 서버가 꺼져 있어도 화면이 죽지 않게 합니다.
export function Loading({ text = "Loading…" }: { text?: string }) {
  return <p className="py-10 text-center text-stone" role="status">{text}</p>;
}

export function ErrorBox({ message, onRetry }: { message: string; onRetry: () => void }) {
  return (
    <div className="rounded-2xl border border-line bg-paper p-5 text-center" role="alert">
      <p className="mb-3">{message}</p>
      <button type="button" onClick={onRetry} className="min-h-11 rounded-[10px] bg-tangerine px-5 font-semibold text-white">Try again</button>
    </div>
  );
}
