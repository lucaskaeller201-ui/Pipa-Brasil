// D-163: desinstalador do app offline antigo do PIPA BRASIL.
// O service worker antigo guardava o jogo (90 MB) no cache do Safari e servia
// a versão velha. Este o substitui: apaga o cache e se desinstala. Não
// intercepta nada (sem "fetch"): tudo vem direto do site.
self.addEventListener('install', function () {
	self.skipWaiting();
});
self.addEventListener('activate', function (event) {
	event.waitUntil(
		caches.keys()
			.then(function (ks) { return Promise.all(ks.map(function (k) { return caches.delete(k); })); })
			.then(function () { return self.registration.unregister(); })
	);
});
