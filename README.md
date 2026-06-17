# AristaFlow BPM — C# Examples

C# and PowerShell examples for the [AristaFlow BPM](https://www.aristaflow.com) platform,
using the [`AristaFlow.BPM.Client`](https://www.nuget.org/packages/AristaFlow.BPM.Client) NuGet package.

## Prerequisites

- [.NET 10 SDK](https://dotnet.microsoft.com/download) (for C# examples)
- PowerShell 7+ (for `.ps1` examples — no .NET build needed)
- A running AristaFlow BPM server

## Examples

### start-process

Authenticates, finds the newest instantiable template version for a given process type,
and starts a new instance with optional input data.

#### C# (.NET)

```bash
cd start-process
dotnet run -- \
  --base-url http://your-bpm-server/AristaFlowREST \
  --user supervisor --password password \
  --process-type "de.aristaflow.example.MyProcess" \
  --input "CustomerName=Acme Corp" --input "OrderId=12345"
```

#### PowerShell (no build required)

```powershell
.\start-process\StartProcess.ps1 `
    -BaseUrl "http://your-bpm-server/AristaFlowREST" `
    -UserName "supervisor" `
    -Password "password" `
    -CallerUri "https://powershell-client" `
    -ProcessType "de.aristaflow.example.MyProcess" `
    -InputData @{ CustomerName = "Acme Corp"; OrderId = "12345" }
```

## Local development

To run the examples against a locally built version of the client library before it is
published to NuGet.org:

1. In the `bpm-cs` repository, pack the library:
   ```bash
   scripts/pack-and-publish.sh
   # produces bpm-cs/packages/AristaFlow.BPM.Client.*.nupkg
   ```

2. In `nuget.config` in this repo, uncomment and adjust the local feed path:
   ```xml
   <add key="local" value="../../bpm-cs/packages/" />
   ```

3. Run `dotnet restore` — NuGet will pick up the local package.
