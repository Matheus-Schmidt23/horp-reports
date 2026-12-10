# HORP Reports

Dashboard de resultados de tráfego pago do HO (Google Pesquisa, YouTube, Facebook e Instagram) para 2024, 2025 e 2026.

## Abrir

Online: **https://horp.vercel.app** (Vercel, projeto `horp`). Cada push na branch `main` publica a versão nova automaticamente. Só o `Dashboard HO.html` vai para o site (veja `.vercelignore`).

Localmente:

Abra `Dashboard HO.html` no navegador (Chrome, Edge ou Safari) e digite a senha. Os dados ficam criptografados dentro do arquivo (AES-256 com chave derivada da senha) e só aparecem depois do login.

## Estrutura

| Caminho | Conteúdo |
|---|---|
| `Dashboard HO.html` | Dashboard final, arquivo único com dados criptografados e capas embutidas |
| `Capas/` | Capas originais geradas no Magnific (PNG 2048 px) |
| `_build/template.html` | Código-fonte da página |
| `_build/parse.ps1` | Lê os CSVs de `Reports Data/` e gera `data.json` |
| `_build/build.ps1` | Criptografa `data.json` com a senha e gera o dashboard |

Os CSVs, PDFs e o `data.json` **não** são versionados (veja `.gitignore`), pois contêm dados do cliente sem criptografia.

## Atualizar os dados

No PowerShell, a partir da pasta do projeto:

```powershell
& .\_build\parse.ps1 -Src ".\Reports Data" -Out ".\_build\data.json"
```

```powershell
& .\_build\build.ps1 -Dir ".\_build" -Out ".\Dashboard HO.html" -Pass "<senha>"
```
