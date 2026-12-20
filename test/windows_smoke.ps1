param([switch]$ParentFirst)
$ErrorActionPreference='Stop'
Add-Type @'
using System;
using System.Runtime.InteropServices;
using System.Text;
public class StudyWindowSmoke {
 public delegate bool Callback(IntPtr hwnd,IntPtr data);
 [DllImport("user32.dll")] public static extern bool EnumThreadWindows(uint t,Callback c,IntPtr d);
 [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h,uint m,IntPtr w,IntPtr l);
 [DllImport("user32.dll",CharSet=CharSet.Unicode)] public static extern int GetWindowText(IntPtr h,StringBuilder b,int n);
 [DllImport("user32.dll")] public static extern int GetWindowLong(IntPtr h,int index);
 [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
 [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h,int action);
 public static IntPtr main,mini;
 public static bool Find(IntPtr h,IntPtr d){
 var b=new StringBuilder(256);GetWindowText(h,b,256);
 if(b.ToString()=="StudyDeck")main=h;
 if(b.ToString()=="StudyDeck Mini")mini=h;
 return true;
 }
}
'@
$p=Start-Process -FilePath "$PSScriptRoot\..\build\windows\x64\runner\Release\study_deck.exe" -WindowStyle Hidden -ArgumentList '--desk' -PassThru
try {
 for ($i=0;$i -lt 24;$i++){
    Start-Sleep -Milliseconds 1000
    $p.Refresh()
    if($p.HasExited){ throw "Exit $($p.ExitCode)" }
    foreach ($thread in $p.Threads){[void][StudyWindowSmoke]::EnumThreadWindows($thread.Id,[StudyWindowSmoke]::Find,[IntPtr]::Zero)}
    $child=Get-CimInstance Win32_Process -Filter "ParentProcessId=$($p.Id) AND Name='study_deck.exe'" | Select-Object -First 1
    if($child){
        $mini=[System.Diagnostics.Process]::GetProcessById($child.ProcessId); [void]$mini.Handle
        foreach ($thread in $mini.Threads){[void][StudyWindowSmoke]::EnumThreadWindows($thread.Id,[StudyWindowSmoke]::Find,[IntPtr]::Zero)}
    }
    if([StudyWindowSmoke]::mini -ne [IntPtr]::Zero){break}
 }
 if([StudyWindowSmoke]::main -eq [IntPtr]::Zero){throw 'Main window missing'}
 if([StudyWindowSmoke]::mini -eq [IntPtr]::Zero){throw 'Companion missing'}
 Start-Sleep -Milliseconds 3000; Write-Output "before minimize $($p.HasExited)"
 if(!([StudyWindowSmoke]::GetWindowLong([StudyWindowSmoke]::mini,-20) -band 8)){throw 'Companion is not topmost'}
 [void][StudyWindowSmoke]::ShowWindow([StudyWindowSmoke]::main,6)
 Start-Sleep -Milliseconds 1500; Write-Output "after minimize $($p.HasExited)"; if(![StudyWindowSmoke]::IsWindowVisible([StudyWindowSmoke]::mini)){throw 'Companion hidden'}
 if($ParentFirst){
    [void][StudyWindowSmoke]::PostMessage([StudyWindowSmoke]::main,16,[IntPtr]::Zero,[IntPtr]::Zero)
    if(!$p.WaitForExit(8000) -or !$mini.WaitForExit(8000)){throw 'Child remained after parent exit'}
    Write-Output "exit values parent=[$($p.ExitCode)] child=[$($mini.ExitCode)]"; if($p.ExitCode -ne 0 -or $mini.ExitCode -ne 0){throw 'Abnormal shutdown'}
    Write-Output 'PASS parent exits first, companion closed'
    return
 }
 [void][StudyWindowSmoke]::PostMessage([StudyWindowSmoke]::mini,16,[IntPtr]::Zero,[IntPtr]::Zero)
 Start-Sleep -Milliseconds 1000
 if($p.HasExited -or [StudyWindowSmoke]::IsWindowVisible([StudyWindowSmoke]::mini)){throw 'Companion close failed'}
 Write-Output 'PASS main, independent topmost companion, minimize and companion close'
} finally {
 if(!$p.HasExited -and [StudyWindowSmoke]::main -ne [IntPtr]::Zero){
 [void][StudyWindowSmoke]::PostMessage([StudyWindowSmoke]::main,16,[IntPtr]::Zero,[IntPtr]::Zero)
 if(!$p.WaitForExit(8000)){throw 'Main close timeout'}
 Write-Output "Exit $($p.ExitCode)"
 if($p.ExitCode -ne 0){throw 'Abnormal main exit'}
 }
}


