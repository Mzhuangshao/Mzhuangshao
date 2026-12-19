<#
.SYNOPSIS
    批量或单个拉取本地化静态徽章 SVG 到 assets/badges/ 目录。

.DESCRIPTION
    默认读取同目录下的 badges.json，优先从 img.shields.io 拉取 flat 风格 SVG；
    若指定了 logo 但 Shields.io 未收录（或配置 source="custom"），自动回退到 custom-icon-badges.demolab.com。

.EXAMPLE
    # 按 badges.json 拉取所有缺失的徽章（已存在的会跳过）
    .\fetch-badges.ps1

.EXAMPLE
    # 强制重新拉取全部徽章（例如修改了颜色或样式）
    .\fetch-badges.ps1 -Force

.EXAMPLE
    # 仅重新拉取指定名称的徽章
    .\fetch-badges.ps1 -Only windows,vscode,mcfunction -Force

.EXAMPLE
    # 临时快速生成单个新徽章
    .\fetch-badges.ps1 -Name rust -Message "Rust" -Color "DEA584" -Logo "rust" -LogoColor "white"
#>
param(
    [string[]]$Only = @(),
    [switch]$Force,
    [string]$Style = "flat",

    # 单枚快速拉取参数
    [string]$Name = "",
    [string]$Label = "",
    [string]$Message = "",
    [string]$Color = "0078D6",
    [string]$Logo = "",
    [string]$LogoColor = "white",
    [ValidateSet("auto", "shields", "custom")]
    [string]$Source = "auto"
)

$ErrorActionPreference = "Stop"
$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

function Build-BadgeUrl {
    param(
        [string]$BaseHost,
        [string]$LabelText,
        [string]$MessageText,
        [string]$ColorHex,
        [string]$BadgeStyle,
        [string]$LogoSlug,
        [string]$LogoClr
    )
    $parts = New-Object 'System.Collections.Generic.List[string]'
    $parts.Add("label=" + [System.Uri]::EscapeDataString($LabelText))
    $parts.Add("message=" + [System.Uri]::EscapeDataString($MessageText))
    $parts.Add("color=" + [System.Uri]::EscapeDataString($ColorHex))
    $parts.Add("style=" + [System.Uri]::EscapeDataString($BadgeStyle))
    if (-not [string]::IsNullOrWhiteSpace($LogoSlug)) {
        $parts.Add("logo=" + [System.Uri]::EscapeDataString($LogoSlug))
    }
    if (-not [string]::IsNullOrWhiteSpace($LogoClr)) {
        $parts.Add("logoColor=" + [System.Uri]::EscapeDataString($LogoClr))
    }
    return "https://$BaseHost/static/v1?" + ($parts -join "&")
}

function Fetch-Svg {
    param([string]$Url)
    $content = & curl.exe -sS --fail --max-time 15 $Url
    if ($LASTEXITCODE -ne 0) {
        return $null
    }
    $text = ($content -join "`n")
    if ($text -notmatch '<svg') {
        return $null
    }
    return $text
}

function Process-Badge {
    param($Item)
    $outPath = Join-Path $scriptDir "$($Item.name).svg"
    if ((Test-Path $outPath) -and (-not $Force)) {
        Write-Host "[SKIP] $($Item.name).svg (已存在，加 -Force 可覆盖)" -ForegroundColor DarkGray
        return $true
    }

    $src = if ($Item.PSObject.Properties['source'] -and $Item.source) { $Item.source } else { "auto" }
    $labelVal = if ($Item.PSObject.Properties['label'] -and $null -ne $Item.label) { [string]$Item.label } else { "" }
    $msgVal = [string]$Item.message
    $colorVal = [string]$Item.color
    $logoVal = if ($Item.PSObject.Properties['logo'] -and $null -ne $Item.logo) { [string]$Item.logo } else { "" }
    $logoColorVal = if ($Item.PSObject.Properties['logoColor'] -and $null -ne $Item.logoColor) { [string]$Item.logoColor } else { "" }

    $svg = $null
    $usedHost = ""

    if ($src -eq "custom") {
        $url = Build-BadgeUrl -BaseHost "custom-icon-badges.demolab.com" -LabelText $labelVal -MessageText $msgVal -ColorHex $colorVal -BadgeStyle $Style -LogoSlug $logoVal -LogoClr $logoColorVal
        $svg = Fetch-Svg -Url $url
        $usedHost = "custom-icon-badges"
    } else {
        $url = Build-BadgeUrl -BaseHost "img.shields.io" -LabelText $labelVal -MessageText $msgVal -ColorHex $colorVal -BadgeStyle $Style -LogoSlug $logoVal -LogoClr $logoColorVal
        $svg = Fetch-Svg -Url $url
        $usedHost = "shields.io"

        # 若要求了 logo 但 Shields.io 未渲染图标，自动回退到 custom-icon-badges
        if ($src -eq "auto" -and -not [string]::IsNullOrWhiteSpace($logoVal) -and ($null -eq $svg -or $svg -notmatch '<image ')) {
            $fallbackUrl = Build-BadgeUrl -BaseHost "custom-icon-badges.demolab.com" -LabelText $labelVal -MessageText $msgVal -ColorHex $colorVal -BadgeStyle $Style -LogoSlug $logoVal -LogoClr $logoColorVal
            $fallbackSvg = Fetch-Svg -Url $fallbackUrl
            if ($null -ne $fallbackSvg -and $fallbackSvg -match '<image ') {
                $svg = $fallbackSvg
                $usedHost = "custom-icon-badges (fallback)"
            }
        }
    }

    if ($null -eq $svg) {
        Write-Host "[FAIL] $($Item.name).svg 拉取失败" -ForegroundColor Red
        return $false
    }

    [System.IO.File]::WriteAllText($outPath, $svg, $utf8NoBom)
    $hasIcon = $svg -match '<image '
    Write-Host ("[OK]   {0,-22} <- {1,-28} (icon={2}, {3} B)" -f "$($Item.name).svg", $usedHost, $hasIcon, $svg.Length) -ForegroundColor Green
    return $true
}

if (-not [string]::IsNullOrWhiteSpace($Name)) {
    if ([string]::IsNullOrWhiteSpace($Message)) {
        $Message = $Name
    }
    $Force = $true
    $single = [PSCustomObject]@{
        name      = $Name
        label     = $Label
        message   = $Message
        color     = $Color
        logo      = $Logo
        logoColor = $LogoColor
        source    = $Source
    }
    if (Process-Badge -Item $single) {
        Write-Host ""
        Write-Host "可复制到根目录 README.md：" -ForegroundColor Cyan
        Write-Host "![$Message](assets/badges/$Name.svg)"
    }
    exit 0
}

$manifestPath = Join-Path $scriptDir "badges.json"
if (-not (Test-Path $manifestPath)) {
    throw "未找到清单文件: $manifestPath"
}

$rawJson = [System.IO.File]::ReadAllText($manifestPath, $utf8NoBom)
$badges = $rawJson | ConvertFrom-Json

if ($Only.Count -gt 0) {
    $badges = $badges | Where-Object { $Only -contains $_.name }
}

$failed = 0
foreach ($b in $badges) {
    if (-not (Process-Badge -Item $b)) {
        $failed++
    }
}

Write-Host ""
if ($failed -eq 0) {
    Write-Host "全部完成，共处理 $($badges.Count) 枚徽章。" -ForegroundColor Cyan
} else {
    Write-Host "完成，但有 $failed 枚徽章拉取失败。" -ForegroundColor Yellow
    exit 1
}
