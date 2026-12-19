# ============================================================
# UniShop - Évaluation 1 : déploiement automatisé sur Apache Tomcat 11 (Windows PowerShell)
#
#   $env:CATALINA_HOME = "C:\apache-tomcat-11.0.x"
#   $env:DB_PASSWORD   = "UniShop#2026"
#   .\scripts\deploy.ps1 [-War chemin\UniShop.war]
# ============================================================
param([string]$War = "")
$ErrorActionPreference = "Stop"
$Here = Split-Path -Parent $PSScriptRoot
if (-not $War) { $War = Join-Path $Here "UniShop\target\UniShop.war" }
if (-not (Test-Path $War)) { $War = Join-Path $Here "UniShop.war.original" }

if (-not $env:CATALINA_HOME) { throw "Définir CATALINA_HOME" }
if (-not $env:DB_PASSWORD)   { throw "Définir DB_PASSWORD" }
$DbUrl  = if ($env:DB_URL)  { $env:DB_URL }  else { "jdbc:mysql://localhost:3306/unishop_db?useSSL=false&serverTimezone=UTC&allowPublicKeyRetrieval=true" }
$DbUser = if ($env:DB_USER) { $env:DB_USER } else { "unishop_user" }
$Port   = if ($env:TOMCAT_PORT) { $env:TOMCAT_PORT } else { "8080" }
$Tc = $env:CATALINA_HOME

Write-Host "==> 1. Environnement" -ForegroundColor Cyan
java -version
& "$Tc\bin\version.bat"

Write-Host "==> 2. Pilote MySQL dans $Tc\lib" -ForegroundColor Cyan
if (-not (Get-ChildItem "$Tc\lib\mysql-connector-j-*.jar" -ErrorAction SilentlyContinue)) {
  $jar = "$env:TEMP\mysql-connector-j-9.4.0.jar"
  Invoke-WebRequest "https://repo1.maven.org/maven2/com/mysql/mysql-connector-j/9.4.0/mysql-connector-j-9.4.0.jar" -OutFile $jar
  Copy-Item $jar "$Tc\lib\"
}

Write-Host "==> 3. Injection de db.properties dans une copie du WAR" -ForegroundColor Cyan
$Work = Join-Path $env:TEMP ("unishop-" + [guid]::NewGuid())
New-Item -ItemType Directory -Path "$Work\WEB-INF\classes" | Out-Null
Copy-Item $War "$Work\UniShop.war"
"db.url=$DbUrl`ndb.user=$DbUser`ndb.password=$($env:DB_PASSWORD)" |
  Set-Content -Encoding ascii "$Work\WEB-INF\classes\db.properties"
Push-Location $Work; jar uf UniShop.war WEB-INF/classes/db.properties; Pop-Location

Write-Host "==> 4. Arrêt / nettoyage / déploiement" -ForegroundColor Cyan
try { & "$Tc\bin\shutdown.bat" | Out-Null; Start-Sleep 5 } catch {}
Remove-Item -Recurse -Force "$Tc\webapps\UniShop", "$Tc\webapps\UniShop.war", "$Tc\work\Catalina\localhost\UniShop" -ErrorAction SilentlyContinue
Copy-Item "$Work\UniShop.war" "$Tc\webapps\UniShop.war"
& "$Tc\bin\startup.bat"

Write-Host "==> 5. Vérification" -ForegroundColor Cyan
$Base = "http://localhost:$Port/UniShop"
for ($i = 0; $i -lt 30; $i++) {
  try { if ((Invoke-WebRequest "$Base/produits" -UseBasicParsing).StatusCode -eq 200) { break } } catch { Start-Sleep 2 }
}
foreach ($p in "/produits", "/recherche?q=Accessoires", "/produit?id=1", "/commande?id=1", "/produit?id=999") {
  try { $c = (Invoke-WebRequest "$Base$p" -UseBasicParsing).StatusCode } catch { $c = $_.Exception.Response.StatusCode.value__ }
  "{0,-28} -> HTTP {1}" -f $p, $c
}
Write-Host "Ouvrir : $Base/produits"
