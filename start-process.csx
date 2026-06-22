#!/usr/bin/env dotnet-script
// Start an AristaFlow BPM process instance by process type.
// No build step required — run directly with dotnet-script.
//
// Install dotnet-script (one-time):
//   dotnet tool install -g dotnet-script
//
// Run:
//   dotnet script start-process.csx -- \
//     --base-url http://your-bpm-server/AristaFlowREST \
//     --user supervisor --password password \
//     --process-type "de.aristaflow.example.MyProcess" \
//     --input "CustomerName=Acme Corp" --input "OrderId=12345" \
//     [--no-verify-ssl]         # disable TLS certificate verification (self-signed / custom CA)

#r "nuget: AristaFlow.BPM.Client, 1.0.0"

using AristaFlow.BPM.Client;

var cliArgs   = ParseArgs(Args.ToArray());
var baseUrl   = Require(cliArgs, "--base-url");
var userName  = Require(cliArgs, "--user");
var password  = Require(cliArgs, "--password");
var procType  = Require(cliArgs, "--process-type");
var callerUri   = cliArgs.GetValueOrDefault("--caller-uri", new List<string> { "https://csharp-client" })[0];
var noVerifySsl = cliArgs.ContainsKey("--no-verify-ssl");

var inputData = cliArgs.GetValueOrDefault("--input", new List<string>())
    .Where(pair => pair.Contains('='))
    .Select(pair => (key: pair[..pair.IndexOf('=')], value: pair[(pair.IndexOf('=') + 1)..]))
    .ToDictionary(t => t.key, t => t.value);

var config  = new AristaFlowConfiguration { BaseUrl = baseUrl, CallerUri = callerUri, VerifySsl = !noVerifySsl };
var client  = new AristaFlowClient(config);

Console.WriteLine($"Authenticating as '{userName}'...");
var session = await client.CreateClientServiceAsync(userName, password);

Console.WriteLine($"Starting process instance of type '{procType}'...");
var result = await session.ProcessService.StartByTypeAsync(procType,
    inputData.Count > 0 ? inputData : null);

Console.WriteLine();
Console.WriteLine("Process instance started successfully!");
Console.WriteLine($"  Instance ID : {result.InstId}");
Console.WriteLine($"  Log ID      : {result.LogId}");

// ---- helpers ----
Dictionary<string, List<string>> ParseArgs(string[] args)
{
    var result = new Dictionary<string, List<string>>(StringComparer.OrdinalIgnoreCase);
    for (int i = 0; i < args.Length; i++)
    {
        if (!args[i].StartsWith("--")) continue;
        var key = args[i];
        if (!result.TryGetValue(key, out var list))
            result[key] = list = new List<string>();
        if (i + 1 < args.Length && !args[i + 1].StartsWith("--"))
            list.Add(args[++i]);
    }
    return result;
}

string Require(Dictionary<string, List<string>> d, string key)
{
    if (!d.TryGetValue(key, out var v) || v.Count == 0)
        throw new ArgumentException($"Required argument '{key}' is missing.");
    return v[0];
}
