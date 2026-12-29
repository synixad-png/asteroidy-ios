using System;using System.Diagnostics;using System.Security.Cryptography;using System.Runtime.InteropServices;using Asteroidy;
static class P{
 static void Main(){
  var t=Stopwatch.StartNew();int last=-1;var proc=Process.GetCurrentProcess();
  MusicWork955.Start(v=>{if(v/50!=last){last=v/50;Console.WriteLine($"WORK {v} heap={GC.GetTotalMemory(false)} rss={proc.WorkingSet64} peak={proc.PeakWorkingSet64} elapsed={t.Elapsed}");}});
  try{var pcm=NightTrace.Generate(x=>Console.WriteLine($"PHASE {x} heap={GC.GetTotalMemory(false)} rss={proc.WorkingSet64}"));Console.WriteLine("NIGHT_TRACE_COMPLETE samples="+pcm.Length+" sha="+Convert.ToHexString(SHA256.HashData(MemoryMarshal.AsBytes(pcm.AsSpan()))).ToLowerInvariant()+" peak="+proc.PeakWorkingSet64+" elapsed="+t.Elapsed);}
  finally{MusicWork955.Stop();}
 }
}
