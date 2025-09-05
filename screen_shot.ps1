# Wait 10 seconds
Write-Output "Waiting 10 seconds before taking screenshot..."
Start-Sleep -Seconds 10

# Load required .NET assemblies
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

# Get screen size
$screen = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds

# Create bitmap and graphics objects
$bitmap = New-Object System.Drawing.Bitmap $screen.Width, $screen.Height
$graphics = [System.Drawing.Graphics]::FromImage($bitmap)
$graphics.CopyFromScreen($screen.Location, [System.Drawing.Point]::Empty, $screen.Size)

# Define screenshot path
$savePath = "$env:USERPROFILE\Pictures\screenshot.png"
$bitmap.Save($savePath, [System.Drawing.Imaging.ImageFormat]::Png)
Write-Output "Screenshot saved to $savePath"

# Upload screenshot to Node API using HttpWebRequest (binary safe)
$apiUrl = "http://192.168.18.137:3000/api/upload"
Write-Output "Uploading screenshot to $apiUrl..."

$boundary = [System.Guid]::NewGuid().ToString()
$LF = "`r`n"

# Build multipart headers
$header = "--$boundary$LF"
$header += "Content-Disposition: form-data; name=`"file`"; filename=`"screenshot.png`"$LF"
$header += "Content-Type: image/png$LF$LF"

$footer = "$LF--$boundary--$LF"

# Convert headers to bytes
$headerBytes = [System.Text.Encoding]::ASCII.GetBytes($header)
$footerBytes = [System.Text.Encoding]::ASCII.GetBytes($footer)

# Read file bytes
$fileBytes = [System.IO.File]::ReadAllBytes($savePath)

# Combine all bytes
$bodyBytes = New-Object byte[] ($headerBytes.Length + $fileBytes.Length + $footerBytes.Length)
[System.Buffer]::BlockCopy($headerBytes, 0, $bodyBytes, 0, $headerBytes.Length)
[System.Buffer]::BlockCopy($fileBytes, 0, $bodyBytes, $headerBytes.Length, $fileBytes.Length)
[System.Buffer]::BlockCopy($footerBytes, 0, $bodyBytes, $headerBytes.Length + $fileBytes.Length, $footerBytes.Length)

# Create request
$request = [System.Net.HttpWebRequest]::Create($apiUrl)
$request.Method = "POST"
$request.ContentType = "multipart/form-data; boundary=$boundary"
$request.ContentLength = $bodyBytes.Length

# Write body
$stream = $request.GetRequestStream()
$stream.Write($bodyBytes, 0, $bodyBytes.Length)
$stream.Close()

# Get response
try {
    $response = $request.GetResponse()
    $reader = New-Object System.IO.StreamReader($response.GetResponseStream())
    $respText = $reader.ReadToEnd()
    $response.Close()
    Write-Output "Screenshot uploaded successfully!"
    Write-Output $respText
  
# Parse JSON
$responseJson = $respText | ConvertFrom-Json

# Extract file URL safely
$fileUrl = $responseJson.fileUrl

if ([string]::IsNullOrEmpty($fileUrl)) {
    Write-Output "Error: fileUrl is null or empty."
} else {
    Write-Output "Opening uploaded screenshot in browser: $fileUrl"
    Start-Process $fileUrl
}
}
catch {
    Write-Output "Upload failed."
    Write-Output $_
}
