# AristaFlow BPM — C# Examples

C# and PowerShell examples for the [AristaFlow BPM](https://www.aristaflow.com) platform,
using the `AristaFlow.BPM.Client` NuGet package.

## Prerequisites

- [.NET 10 SDK](https://dotnet.microsoft.com/download) (for C# and `.csx` examples)
- PowerShell 7+ (for `.ps1` examples — no .NET build needed)
- A running AristaFlow BPM server

## NuGet credentials

The AristaFlow NuGet feed requires authentication. Set these environment variables before
running any example that restores packages:

```bash
export NUGET_ARISTAFLOW_USER=<your-nexus-username>
export NUGET_ARISTAFLOW_PASS=<your-nexus-password>
```

## Examples

### start-process

Authenticates, finds the newest instantiable template version for a given process type,
and starts a new instance with optional input data.

#### C# script (no build required)

Requires [`dotnet-script`](https://github.com/dotnet-script/dotnet-script) (one-time install):

```bash
dotnet tool install -g dotnet-script
```

```bash
dotnet script start-process.csx -- \
  --base-url http://your-bpm-server/AristaFlowREST \
  --user supervisor --password password \
  --process-type "de.aristaflow.example.MyProcess" \
  --input "CustomerName=Acme Corp" --input "OrderId=12345"
```

#### C# (.NET project)

```bash
cd start-process
dotnet run -- \
  --base-url http://your-bpm-server/AristaFlowREST \
  --user supervisor --password password \
  --process-type "de.aristaflow.example.MyProcess" \
  --input "CustomerName=Acme Corp" --input "OrderId=12345"
```

#### SSL / custom CA certificates

If your BPM server uses a self-signed certificate or an internal CA that is not in the
system trust store, pass `--no-verify-ssl` to skip TLS certificate verification:

```bash
dotnet run -- --base-url https://your-bpm-server/AristaFlowREST \
  --user supervisor --password password \
  --process-type "de.aristaflow.example.MyProcess" \
  --no-verify-ssl
```

> **Note:** Only use `--no-verify-ssl` in controlled environments. Skipping verification
> exposes the connection to potential man-in-the-middle attacks.

#### PowerShell (no .NET required)

```powershell
.\start-process\StartProcess.ps1 `
    -BaseUrl "http://your-bpm-server/AristaFlowREST" `
    -UserName "supervisor" `
    -Password "password" `
    -CallerUri "https://powershell-client" `
    -ProcessType "de.aristaflow.example.MyProcess" `
    -InputData @{ CustomerName = "Acme Corp"; OrderId = "12345" }
```
