// 다른 지도 앱으로 넘기는 주소. 이름으로 검색하는 주소라 앱이 있으면 앱으로 열립니다.
export const naverMapUrl = (q: string) => `https://map.naver.com/p/search/${encodeURIComponent(q)}`;
/** 좌표 그대로 핀을 찍는 지도(관리자가 AI 가 준 좌표를 확인할 때). 이름 검색과 달리 좌표가 틀리면 바로 보입니다. */
export const coordMapUrl = (lat: number, lng: number) => `https://www.google.com/maps/search/?api=1&query=${lat},${lng}`;
export const kakaoMapUrl = (q: string) => `https://map.kakao.com/link/search/${encodeURIComponent(q)}`;
