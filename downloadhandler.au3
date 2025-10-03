#include <MsgBoxConstants.au3>

; ##################################################################################
; USAGE:
; To use this function in your main script, save this file as a .au3 file 
; (e.g., video_downloader_function.au3) and include it:
; 
;   #include "video_downloader_function.au3"
;
; Example Call:
;   Local $sUrlOrPath = "https://www.youtube.com/watch?v=dQw4w9WgXcQ"
;   Local $sFinalResult = DownloadVideoIfURL($sUrlOrPath, "project_clip", "720")
;
;   MsgBox(0, "Result", "The result is: " & $sFinalResult)
;
; ##################################################################################


; Function: DownloadVideoIfURL
; -------------------------------------
; Checks if the input string is a recognizable video URL (must have protocol and video indicators).
; If it is a video URL, it attempts to download the video using the external EXE and 
; returns the absolute file path upon success.
; If it is not a video URL, it returns the original input string.
;
; Parameters:
;   $sInputString: The string to check (URL or regular text).
;   $sOutputName: (Optional) Base name for the saved video file. Defaults to "downloaded_media".
;   $sResolution: (Optional) Max resolution for YouTube downloads (e.g., "720"). Defaults to "1080".
;
; Returns:
;   The absolute path to the downloaded video (string) OR the original $sInputString (string)
;   OR an empty string ("") upon a critical download failure.
;
Func DownloadVideoIfURL($sInputString, $sResolution = "1080")
    ; --- 1. Internal Configuration (Make this function self-contained) ---
    ; NOTE: These constants are LOCAL to this function.
    
    ; Path to your compiled Python EXE (e.g., C:\Dist\loopHandler.exe)
    Local Const $sVideoDownloaderExe = @ScriptDir & "\bin\tools\downloader.exe"
    
    ; The name of the temporary file written by the Python EXE
    Local Const $sTempPathFilename = "download_path.tmp"

    ; --- 2. Basic URL Check ---
    Local $bIsVideoURL = False
    
    ; Check 1: Must contain a valid protocol (http or https)
    Local $bHasProtocol = StringInStr($sInputString, "http://") Or StringInStr($sInputString, "https://")
    
    If $bHasProtocol Then
        ; Check 2: Video Host/Extension check
        If StringInStr($sInputString, "youtube.com") Or StringInStr($sInputString, "youtu.be") Then
            $bIsVideoURL = True
        ; Check 3: Direct video file link
        ElseIf StringInStr($sInputString, ".mp4") Or StringInStr($sInputString, ".mkv") Or StringInStr($sInputString, ".webm") Then
            $bIsVideoURL = True
        EndIf
    EndIf
    
    ; If not recognized as a video URL, return the original string immediately
    If Not $bIsVideoURL Then
        Return $sInputString
    EndIf
    
    ; --- 3. Download Execution (Only if it's a URL) ---
    Local $sVideoURL = $sInputString ; Use the input string as the URL
    Local $sDownloadedPath = ""
    
    ; Define Command-line arguments
    Local $sArgs = '"' & $sVideoURL &'" -r ' & $sResolution
    Local $sCommand = '"' & $sVideoDownloaderExe & '" ' & $sArgs
    
    ; Variables for RunWait
    Local $iExitCode = -1

    ; Run the executable, capturing status messages to stderr
    ; Args: (Command, WorkingDir, ShowFlag, ProcessID, Flag, sStdoutRead, sStderrRead)
    $iExitCode = RunWait($sCommand)

    ; Define the full path to the temporary file
    Local $sTempFilePath = @WorkingDir & "\" & $sTempPathFilename

    ; --- 4. Handling Results (Reading the Path from the Temp File) ---
    If $iExitCode = 0 Then
        ; SUCCESS: Exit Code 0 means the Python script successfully wrote the path.
        If FileExists($sTempFilePath) Then
            $sDownloadedPath = FileRead($sTempFilePath)
            FileDelete($sTempFilePath) ; CRITICAL: Clean up the temp file
            
            ; Remove any leading/trailing whitespace (newlines)
            $sDownloadedPath = StringStripWS($sDownloadedPath, 3) 
            
            ; Return the absolute path
            Return $sDownloadedPath
        Else
            ; Unexpected success code but missing file.
            MsgBox($MB_ICONWARNING, "Download Failed", "Download succeeded (Exit 0), but the path file was not found. Check EXE permissions.")
            Return "" ; Return empty string on unexpected logic error
        EndIf
        
    Else
        ; FAILURE: Exit Code 1. The error message is in $sStderr.
        MsgBox($MB_ICONERROR, "Download Failed", "The download failed (Exit 1) for URL")
        Return "" ; Return empty string on download failure
    EndIf
EndFunc

