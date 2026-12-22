using Microsoft.Windows.EventTracing;
using Microsoft.Windows.EventTracing.Cpu;
using Microsoft.Windows.EventTracing.Symbols;

if (args.Length != 1)
{
    Console.Error.WriteLine("Usage: trace-analysis <trace.etl>");
    return;
}

static double Ms(TraceDuration? d) => d.HasValue ? (double)d.Value.Duration.TotalMilliseconds : -1;
static string Proc(Microsoft.Windows.EventTracing.Processes.IProcess? p) => p == null ? "<none>" : $"{p.ImageName}[{p.Id}]";
static string FrameText(StackFrame f)
{
    string image = f.Image?.FileName ?? f.Image?.Path ?? "?";
    string function = f.Symbol?.FunctionName ?? "";
    return string.IsNullOrEmpty(function) ? $"{image}+0x{f.RelativeVirtualAddress:X}" : $"{image}!{function}";
}
static void DumpStack(string label, IStackSnapshot? stack)
{
    Console.WriteLine(label);
    if (stack == null)
    {
        Console.WriteLine("  <no stack>");
        return;
    }
    int i = 0;
    foreach (var frame in stack.Frames)
    {
        if (!frame.HasValue) continue;
        Console.WriteLine($"  {i:D2} {FrameText(frame)}");
        if (++i >= 28) break;
    }
}

using var trace = TraceProcessor.Create(args[0], new TraceProcessorSettings { AllowLostEvents = true, SuppressFirstTimeSetupMessage = true });
var pendingScheduling = trace.UseCpuSchedulingData();
trace.Process();
var scheduling = pendingScheduling.Result;
Console.WriteLine($"ContextSwitches={scheduling.ContextSwitches.Count} ReadyThreadEvents={scheduling.ReadyThreadEvents.Count} ThreadActivity={scheduling.ThreadActivity.Count}");

var hits = scheduling.ThreadActivity
    .Where(a => a.WaitingDuration.HasValue)
    .Where(a => Ms(a.WaitingDuration) >= 520 && Ms(a.WaitingDuration) <= 630)
    .OrderBy(a => a.StartTime)
    .ToList();

Console.WriteLine($"\n=== 520-630ms waits: {hits.Count} ===");
var groups = hits.GroupBy(a => new
{
    Process = Proc(a.Process),
    a.Thread?.Id,
    Reason = a.SwitchOut?.WaitReason,
    Readying = Proc(a.ReadyingProcess),
    ReadyingTid = a.ReadyingThread?.Id,
    Dpc = a.ReadyThreadEvent?.IsExecutingDeferredProcedureCall
});
foreach (var g in groups.OrderByDescending(g => g.Count()))
{
    var durations = g.Select(a => Ms(a.WaitingDuration)).ToArray();
    Console.WriteLine($"GROUP n={g.Count():D3} {g.Key.Process} tid={g.Key.Id} reason={g.Key.Reason} readiedBy={g.Key.Readying} rtid={g.Key.ReadyingTid} dpc={g.Key.Dpc} dur={durations.Min():F3}..{durations.Max():F3}ms");
    Console.WriteLine("  resumes=" + string.Join(",", g.Take(14).Select(a => a.StartTime.DateTimeOffset.ToLocalTime().ToString("HH:mm:ss.fff"))));
}

Console.WriteLine("\n=== First-stack-per-group ===");
var seen = new HashSet<string>();
foreach (var a in hits)
{
    string key = $"{Proc(a.Process)} tid={a.Thread?.Id} by={Proc(a.ReadyingProcess)} reason={a.SwitchOut?.WaitReason}";
    if (!seen.Add(key)) continue;
    Console.WriteLine($"\n{key}");
    Console.WriteLine($"waitEnd={a.StartTime.DateTimeOffset.ToLocalTime():HH:mm:ss.fffffff} rel={a.StartTime.RelativeTimestamp} wait={Ms(a.WaitingDuration):F3}ms ready={Ms(a.ReadyDuration):F3}ms");
    DumpStack("READYING STACK (who released the wait):", a.ReadyThreadStack);
    DumpStack("SWITCH-IN STACK (where the blocked thread resumed):", a.SwitchIn?.Stack);
}
