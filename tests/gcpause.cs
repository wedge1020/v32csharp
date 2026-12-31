// gcpause.cs -- a collection that comes by itself holds no frame up, however much garbage there is (run with --alloc=gc);
// and nothing that lives is lost or handed out twice while the sweep is still going on
using System;
using System.Collections.Generic;
using Vircon32;

class Thing
{
    public int Id;
    public string Name;
    public int[] Data;
    public Thing Next;
}

class Program
{
    static Thing[] kept = new Thing[300];
    static int bad;

    static void Check(Thing t, int i)
    {
        int n = 0;
        for (Thing k = t; k != null; k = k.Next)
        {
            n++;
            if (k.Name != "thing " + k.Id || k.Id % 300 != i)
                bad++;
            foreach (int d in k.Data)
                if (d != k.Id)
                    bad++;
        }
        if (n < 1 || n > 2)
            bad++;
    }

    static void Main()
    {
        int id = 0, missed = 0, dearest = 0, plain = 0;
        for (int i = 0; i < kept.Length; i++)
            kept[i] = Make(id++);
        v32.GCCollect();
        int first = v32.GCCount();
        for (int frame = 0; frame < 2400; frame++)
        {
            Time.EndFrame();
            int f = Time.FrameCounter(), runs = v32.GCCount();
            // some live on in place of others, some are deleted by hand, most are garbage at once
            for (int i = 0; i < 4; i++)
            {
                Thing t = Make(id++);
                Thing old = kept[t.Id % 300];
                old.Next = null;
                if (i % 3 != 0)
                    t.Next = old;
                kept[t.Id % 300] = t;
                if (i % 3 == 0)
                    v32.Delete(old);
            }
            for (int i = 0; i < 8; i++)
            {
                int[] junk = new int[frame % 7 == 0 ? 90 : 5 + i];
                junk[i % 5] = -1;
            }
            string s = "";
            for (int i = 0; i < 4; i++)
                s += "x" + i;
            Check(kept[frame % 300], frame % 300);
            missed += Time.FrameCounter() - f;
            int c = Time.CycleCounter();
            if (v32.GCCount() != runs) dearest = Math.Max(dearest, c);
            else plain = Math.Max(plain, c);
        }
        for (int i = 0; i < 300; i++)
            Check(kept[i], i);
        Console.WriteLine(v32.GCCount() - first > 3 ? "collected by itself" : $"only {v32.GCCount() - first} collections");
        Console.WriteLine($"{missed} frames missed, {bad} things spoiled");
        // the same collection asked for at a good moment: over as many frames as it takes, and none missed
        for (int i = 0; i < 6000; i++)
        {
            int[] junk = new int[20];
            junk[i % 20] = 1;
            if (Time.CycleCounter() > 150000) Time.EndFrame();
        }
        while (v32.GCIdle(1000000)) Time.EndFrame();        // what a collection of its own had left
        int before = v32.GCCount();
        missed = 0;
        int steps = 0;
        bool more = true;
        while (more)
        {
            Time.EndFrame();
            int f = Time.FrameCounter();
            more = v32.GCIdle(1);
            missed += Time.FrameCounter() - f;
            if (more) steps++;
        }
        for (int i = 0; i < 300; i++)
            Check(kept[i], i);
        Console.WriteLine($"{(steps > 1 ? "several steps" : "one step")}, {v32.GCCount() - before} collection, {missed} frames missed, {bad} things spoiled");
        v32.GCCollect();
        Console.WriteLine(v32.HeapUsed() < 60000 ? "heap ok" : $"heap big {v32.HeapUsed()}");
#if SHOW
        Console.WriteLine($"{dearest} cycles in the dearest frame with a collection, {plain} without");
#endif
    }

    static Thing Make(int id)
    {
        var t = new Thing { Id = id, Name = "thing " + id, Data = new int[3 + id % 11] };
        for (int i = 0; i < t.Data.Length; i++)
            t.Data[i] = id;
        return t;
    }
}
