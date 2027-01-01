extends RefCounted
## Informações do build. O GitHub Actions troca "dev" pelo código do commit
## antes de exportar, para sabermos qual versão está no aparelho.

const COMMIT := "dev"


## D-362: a versão que vai para a Play Store / App Store (preset "Android Loja",
## com a marca "loja") não mostra as ferramentas de teste (diagnóstico).
static func versao_da_loja() -> bool:
	return OS.has_feature("loja")
