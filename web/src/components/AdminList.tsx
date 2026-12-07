"use client";
// 관리자 목록의 공통 틀: 검색 칸, 불러오는 중 · 결과 없음 · 오류, "더 보기". 줄 모양은 children 으로 받습니다.
import { useState, type ReactNode } from "react";
import { ErrorBox, Loading } from "@/components/States";
import { useT } from "@/hooks/useLanguage";
import type { CursorList } from "@/hooks/useAdmin";
import type { HiddenChoice } from "@/lib/admin";
import type { MessageKey } from "@/lib/i18n";

/** 상태 거르기(여행지 · 드라마 같음). */
export const HIDDEN_OPTIONS: { value: HiddenChoice; label: MessageKey }[] = [
  { value: "all", label: "admin.filter.all" }, { value: "visible", label: "admin.spots.visible" }, { value: "hidden", label: "admin.spots.hidden" },
];

/** 목록 거르기 고르기 칸 하나(상태 · 지역). 바꾸면 바로 처음부터 다시 받습니다. */
export function FilterSelect<V extends string>({ label, value, options, onChange }: {
  label: MessageKey;
  value: V;
  options: { value: V; label: MessageKey }[];
  onChange: (v: V) => void;
}) {
  const { t } = useT();
  return (
    <label className="flex items-center gap-2 text-sm text-stone">
      {t(label)}
      <select value={value} onChange={(e) => onChange(e.target.value as V)}
        className="min-h-11 rounded-[10px] border-[1.5px] border-line bg-paper px-2 text-base text-basalt">
        {options.map((o) => <option key={o.value} value={o.value}>{t(o.label)}</option>)}
      </select>
    </label>
  );
}

export function AdminList<T extends { id: string }>({
  list, placeholder, filters, children,
}: {
  list: CursorList<T>;
  placeholder: MessageKey;
  filters?: ReactNode;
  children: (item: T) => ReactNode;
}) {
  const { t } = useT();
  const [q, setQ] = useState("");
  return (
    <div>
      <form
        role="search"
        className="mb-4 flex gap-2"
        onSubmit={(e) => {
          e.preventDefault();
          list.search(q);
        }}
      >
        <input
          type="search"
          value={q}
          onChange={(e) => setQ(e.target.value)}
          placeholder={t(placeholder)}
          aria-label={t(placeholder)}
          maxLength={100}
          className="min-h-11 min-w-0 flex-1 rounded-[10px] border-[1.5px] border-line bg-paper px-3 text-basalt"
        />
        <button type="submit" className="min-h-11 shrink-0 rounded-[10px] bg-basalt px-4 font-semibold text-mist">{t("admin.search")}</button>
      </form>
      {filters && <div className="-mt-1 mb-4 flex flex-wrap gap-x-4 gap-y-2">{filters}</div>}

      {list.status === "loading" && <Loading />}
      {list.status === "error" && <ErrorBox message={t(list.errorKey ?? "admin.error.failed")} onRetry={list.reload} />}
      {list.status === "ready" && list.items.length === 0 && (
        <p className="py-10 text-center text-stone" role="status">{t("admin.empty")}</p>
      )}
      {list.status === "ready" && list.items.length > 0 && (
        <>
          <ul className="m-0 list-none divide-y divide-line rounded-2xl border border-line bg-paper p-0">
            {list.items.map((item) => (
              <li key={item.id} className="p-4">{children(item)}</li>
            ))}
          </ul>
          {list.moreStatus === "error" && (
            <p className="mt-3 text-center text-sm text-tangerine" role="alert">{t(list.errorKey ?? "admin.error.failed")}</p>
          )}
          {list.hasMore && (
            <div className="mt-4 text-center">
              <button
                type="button"
                onClick={list.loadMore}
                disabled={list.moreStatus === "loading"}
                className="min-h-11 rounded-[10px] border-[1.5px] border-line bg-paper px-6 font-semibold text-basalt disabled:opacity-60"
              >
                {t(list.moreStatus === "loading" ? "admin.loadingMore" : "admin.more")}
              </button>
            </div>
          )}
        </>
      )}
    </div>
  );
}
