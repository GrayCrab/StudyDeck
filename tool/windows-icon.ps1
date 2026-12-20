using namespace System.Drawing
using namespace System.Drawing.Drawing2D
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.Drawing
$root=Split-Path $PSScriptRoot
$out=Join-Path $root 'windows/runner/resources/app_icon.ico'
$preview=Join-Path $root 'build/studydeck-icon.png'
[IO.Directory]::CreateDirectory((Split-Path $preview)) | Out-Null

function Get-DeckColor([string]$hex) { [ColorTranslator]::FromHtml("#$hex") }
function Paint-DeckShape($path,$top,$bottom) {
    $brush=[LinearGradientBrush]::new($path.GetBounds(),(Get-DeckColor $top),(Get-DeckColor $bottom),90.0)
    $g.FillPath($brush,$path)
    $brush.Dispose()
    $path.Dispose()
}

# Original 256-unit artwork. Render each frame independently for shell scaling.
function New-DeckFrame([int]$size) {
    $bmp=[Bitmap]::new($size,$size)
    $g=[Graphics]::FromImage($bmp)
    $g.SmoothingMode='AntiAlias'
    $g.PixelOffsetMode='HighQuality'
    $g.ScaleTransform($size/256,$size/256)
    $p=[GraphicsPath]::new()
    $p.AddArc(6,6,106,106,180,90)
    $p.AddArc(144,6,106,106,270,90)
    $p.AddArc(144,144,106,106,0,90)
    $p.AddArc(6,144,106,106,90,90)
    $p.CloseFigure()
    Paint-DeckShape $p '1466CC' '081944'

    # Cyan cover and two leaves, separated by a dark spine.
    $p=[GraphicsPath]::new()
    $p.AddBezier(33,113,75,113,105,134,128,155)
    $p.AddBezier(128,155,152,134,181,113,223,113)
    $p.AddLine(223,113,223,192)
    $p.AddBezier(223,192,181,192,158,205,128,219)
    $p.AddBezier(128,219,98,205,75,192,33,192)
    $p.CloseFigure()
    Paint-DeckShape $p '47F6FF' '0790FF'
    foreach($right in @($false,$true)) {
        $state=$g.Save()
        if($right){$g.TranslateTransform(256,0);$g.ScaleTransform(-1,1)}
        $p=[GraphicsPath]::new()
        $p.AddBezier(49,88,77,89,104,102,128,125)
        $p.AddLine(128,125,128,206)
        $p.AddBezier(128,206,102,186,81,179,49,178)
        $p.CloseFigure()
        Paint-DeckShape $p '103575' '0F3979'
        $p=[GraphicsPath]::new()
        $p.AddBezier(54,79,81,82,102,95,122,114)
        $p.AddLine(122,114,122,190)
        $p.AddBezier(122,190,98,171,84,165,54,161)
        $p.CloseFigure()
        if($right){Paint-DeckShape $p 'F3FFFF' '49D8FB'}
        else{Paint-DeckShape $p 'FFFFFF' 'C5EAFF'}
        $g.Restore($state)
    }
    $p=[GraphicsPath]::new()
    $p.AddBezier(128,25,134,52,139,57,165,63)
    $p.AddBezier(165,63,139,69,134,74,128,101)
    $p.AddBezier(128,101,122,74,117,69,91,63)
    $p.AddBezier(91,63,117,57,122,52,128,25)
    Paint-DeckShape $p 'FFF6AF' 'FFB724'
    if($size -ge 40){
        $g.FillEllipse([Brushes]::White,177,41,10,10)
        $g.FillEllipse([Brushes]::LightCyan,75,49,6,6)
    }
    $g.Dispose()
    $stream=[IO.MemoryStream]::new()
    $bmp.Save($stream,[Imaging.ImageFormat]::Png)
    $bmp.Dispose()
    $bytes=$stream.ToArray()
    $stream.Dispose()
    if($size -eq 256){[IO.File]::WriteAllBytes($preview,$bytes)}
    return ,$bytes
}
$sizes=16,20,24,32,40,48,64,96,128,256
$frames=@{}
$buffer=[IO.MemoryStream]::new()
$writer=[IO.BinaryWriter]::new($buffer)
$writer.Write([uint16]0)
$writer.Write([uint16]1)
$writer.Write([uint16]$sizes.Count)
$offset=6+16*$sizes.Count
foreach($n in $sizes){
    $frames[$n]=New-DeckFrame $n
    $writer.Write([byte]($n%256))
    $writer.Write([byte]($n%256))
    $writer.Write([uint16]0)
    $writer.Write([uint16]1)
    $writer.Write([uint16]32)
    $writer.Write([int]$frames[$n].Length)
    $writer.Write([int]$offset)
    $offset+=$frames[$n].Length
}
foreach($n in $sizes){$writer.Write([byte[]]$frames[$n])}
[IO.File]::WriteAllBytes($out,$buffer.ToArray())
$writer.Dispose()
$buffer.Dispose()
