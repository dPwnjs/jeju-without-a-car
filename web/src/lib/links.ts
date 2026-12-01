// 다른 지도 앱으로 넘기는 주소. 이름으로 검색하는 주소라 앱이 있으면 앱으로 열립니다.
export const naverMapUrl = (q: string) => `https://map.naver.com/p/search/${encodeURIComponent(q)}`;
export const kakaoMapUrl = (q: string) => `https://map.kakao.com/link/search/${encodeURIComponent(q)}`;
