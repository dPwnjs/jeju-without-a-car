// 네이버 지도 5분 세팅 안내. 바뀌지 않는 글이라 화면에 둡니다.
const STEPS = [
  ["Install NAVER Map", "Free on the App Store and Google Play. You can use it without an account."],
  ["Keep your phone in English", "Naver Map follows your phone’s language, so place names, menus and bus info appear in English."],
  ["Search in Korean when English fails", "Small local places often only show up under their Korean name. Every place on this page has a Copy Korean name button for this."],
  ["Tap Directions, then the bus icon", "You’ll see which bus to take, where to get off, and the walking route from the stop to the door."],
];

export function SetupGuide() {
  return (
    <section id="setup" aria-labelledby="setup-h" className="py-7">
      <h2 id="setup-h" className="text-[30px] font-extrabold leading-tight" style={{ fontStretch: "75%" }}>Set up Naver Map</h2>
      <p className="mb-[18px] text-stone">Do this once, before you land.</p>
      <ol>
        {STEPS.map(([title, body], i) => (
          <li key={title} className="grid grid-cols-[44px_1fr] gap-3 border-t border-line py-3.5">
            <span className="text-[30px] font-black leading-none text-tangerine" style={{ fontStretch: "75%" }}>{i + 1}</span>
            <div>
              <h3 className="mb-1 text-lg font-bold">{title}</h3>
              <p className="text-stone">{body}</p>
            </div>
          </li>
        ))}
      </ol>
    </section>
  );
}
