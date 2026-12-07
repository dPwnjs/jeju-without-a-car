// 다른 지도 앱으로 넘기는 주소. 이름으로 검색하는 주소라 앱이 있으면 앱으로 열립니다. (web/src/lib/links.ts)
Uri naverMapUrl(String q) => Uri.parse('https://map.naver.com/p/search/${Uri.encodeComponent(q)}');
Uri kakaoMapUrl(String q) => Uri.parse('https://map.kakao.com/link/search/${Uri.encodeComponent(q)}');
Uri coordMapUrl(double lat, double lng) => Uri.parse('https://www.google.com/maps/search/?api=1&query=$lat,$lng');
