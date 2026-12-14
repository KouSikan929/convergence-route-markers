// Adds the route markers to copies of the Convergence's own files. Compiled on the player's PC by Windows PowerShell (C# 5).
using System; using System.Collections.Generic; using System.IO; using System.IO.Compression; using System.Linq; using System.Runtime.InteropServices; using System.Security.Cryptography; using System.Text;

public class WrongFile : Exception { public WrongFile(string f) : base(f) { } }

public static class Patcher
{
    [DllImport("kernel32", SetLastError = true, CharSet = CharSet.Unicode)] static extern IntPtr LoadLibrary(string path);
    const string OO = "oo2core_6_win64.dll", ZS = "libzstd.dll";
    [DllImport(OO)] static extern long OodleLZ_Decompress(byte[] c, long cl, byte[] r, long rl, int fuzz, int crc, int verb, IntPtr a, long al, IntPtr cb, IntPtr cu, IntPtr m, long ml, int phase);
    [DllImport(OO)] static extern long OodleLZ_Compress(int kind, byte[] r, long rl, byte[] c, int level, IntPtr opt, IntPtr dict, IntPtr lrm, IntPtr m, long ml);
    [DllImport(OO)] static extern IntPtr OodleLZ_CompressOptions_GetDefault(int kind, int level);
    [StructLayout(LayoutKind.Sequential)] struct Buf { public IntPtr p; public UIntPtr size, pos; }
    const CallingConvention CD = CallingConvention.Cdecl;
    [DllImport(ZS, CallingConvention = CD)] static extern IntPtr ZSTD_createCCtx();
    [DllImport(ZS, CallingConvention = CD)] static extern UIntPtr ZSTD_freeCCtx(IntPtr c);
    [DllImport(ZS, CallingConvention = CD)] static extern UIntPtr ZSTD_CCtx_setParameter(IntPtr c, int p, int v);
    [DllImport(ZS, CallingConvention = CD)] static extern UIntPtr ZSTD_compressStream2(IntPtr c, ref Buf o, ref Buf i, int end);
    [DllImport(ZS, CallingConvention = CD)] static extern UIntPtr ZSTD_compressBound(UIntPtr n);
    [DllImport(ZS, CallingConvention = CD)] static extern UIntPtr ZSTD_decompress(byte[] d, UIntPtr dl, byte[] s, UIntPtr sl);
    [DllImport(ZS, CallingConvention = CD)] static extern uint ZSTD_isError(UIntPtr c);
    // the key every regulation.bin of Elden Ring is stored with (public, used by all modding tools)
    const string KEY = "99BFFC366A6BC8C6F5827D093602D676C42892A01C207FB024D3AF4E493FEF99";

    static Dictionary<string, byte[]> patch;
    public static void Init(string patchFile, string zstd, string oodle)
    {
        foreach (string d in new[] { zstd, oodle }) if (LoadLibrary(d) == IntPtr.Zero) throw new Exception("LoadLibrary " + Marshal.GetLastWin32Error() + ": " + d);
        patch = new Dictionary<string, byte[]>();
        using (var r = new BinaryReader(new MemoryStream(Inflate(File.ReadAllBytes(patchFile))), Encoding.UTF8))
            for (int n = r.ReadInt32(); n > 0; n--) { string k = r.ReadString(); patch[k] = r.ReadBytes(r.ReadInt32()); }
    }
    static byte[] Inflate(byte[] b) { using (var d = new DeflateStream(new MemoryStream(b), CompressionMode.Decompress)) using (var o = new MemoryStream()) { d.CopyTo(o); return o.ToArray(); } }
    static string Sha(byte[] b) { using (var h = SHA256.Create()) return BitConverter.ToString(h.ComputeHash(b)).Replace("-", ""); }
    static bool Same(byte[] a, byte[] b) { if (a.Length != b.Length) return false; for (int i = 0; i < a.Length; i++) if (a[i] != b[i]) return false; return true; }
    static void Put(byte[] b, int o, long v, int n) { for (int i = 0; i < n; i++) b[o + i] = (byte)(v >> 8 * i); }
    static int BE(byte[] b, int o) { return b[o] << 24 | b[o + 1] << 16 | b[o + 2] << 8 | b[o + 3]; }
    static void PutBE(byte[] b, int o, int v) { for (int i = 0; i < 4; i++) b[o + i] = (byte)(v >> 24 - 8 * i); }

    // ---- compressed container (DCX); the original header is kept, only the two sizes change
    const int HEAD = 0x4C;
    static byte[] Unpack(byte[] d, string name)
    {
        if (d.Length < HEAD || Encoding.ASCII.GetString(d, 0, 4) != "DCX\0") throw new WrongFile(name);
        int raw = BE(d, 0x1C), size = BE(d, 0x20); string kind = Encoding.ASCII.GetString(d, 0x28, 4); if (raw < 0 || size < 0 || HEAD + size > d.Length) throw new WrongFile(name);
        byte[] c = new byte[size], r = new byte[raw]; Array.Copy(d, HEAD, c, 0, size); long n;
        if (kind == "KRAK") n = OodleLZ_Decompress(c, size, r, raw, 1, 0, 0, IntPtr.Zero, 0, IntPtr.Zero, IntPtr.Zero, IntPtr.Zero, 0, 3);
        else if (kind == "ZSTD") { var e = ZSTD_decompress(r, (UIntPtr)raw, c, (UIntPtr)size); n = ZSTD_isError(e) != 0 ? -1 : (long)e; }
        else throw new WrongFile(name);
        if (n != raw) throw new WrongFile(name); return r;
    }
    static byte[] Pack(byte[] head, byte[] raw)
    {
        byte[] c; int n; bool krak = Encoding.ASCII.GetString(head, 0x28, 4) == "KRAK";
        if (krak)
        {
            int level = head[0x30]; IntPtr def = OodleLZ_CompressOptions_GetDefault(8, level), opt = Marshal.AllocHGlobal(256);
            byte[] o = new byte[64]; Marshal.Copy(def, o, 0, 64); Marshal.Copy(o, 0, opt, 64); Marshal.WriteInt32(opt, 8, 1); Marshal.WriteInt32(opt, 12, 0x40000);     // seekChunkReset, seekChunkLen: as in the game's files
            c = new byte[raw.Length + 274 * (raw.Length / 0x40000 + 1) + 65536]; n = (int)OodleLZ_Compress(8, raw, raw.Length, c, level, opt, IntPtr.Zero, IntPtr.Zero, IntPtr.Zero, 0); Marshal.FreeHGlobal(opt);
        }
        else
        {
            c = new byte[(int)ZSTD_compressBound((UIntPtr)raw.Length)]; IntPtr x = ZSTD_createCCtx(); ZSTD_CCtx_setParameter(x, 100, 15); ZSTD_CCtx_setParameter(x, 101, 16);      // level 15, 64 KB window: as in the game's file
            GCHandle hr = GCHandle.Alloc(raw, GCHandleType.Pinned), hc = GCHandle.Alloc(c, GCHandleType.Pinned);
            var i = new Buf { p = hr.AddrOfPinnedObject(), size = (UIntPtr)raw.Length }; var o = new Buf { p = hc.AddrOfPinnedObject(), size = (UIntPtr)c.Length };
            while ((long)i.pos < raw.Length) if (ZSTD_isError(ZSTD_compressStream2(x, ref o, ref i, 0)) != 0) throw new Exception("zstd");
            for (UIntPtr left; (left = ZSTD_compressStream2(x, ref o, ref i, 2)) != UIntPtr.Zero;) if (ZSTD_isError(left) != 0) throw new Exception("zstd");
            hr.Free(); hc.Free(); ZSTD_freeCCtx(x); n = (int)o.pos;
        }
        if (n <= 0) throw new Exception("compression failed");
        byte[] d = new byte[HEAD + n]; Array.Copy(head, d, HEAD); Array.Copy(c, 0, d, HEAD, n); PutBE(d, 0x1C, raw.Length); PutBE(d, 0x20, n);
        if (krak) Array.Resize(ref d, d.Length + 15 & ~15);
        if (!Same(Unpack(d, "check"), raw)) throw new Exception("compression check failed"); return d;
    }
    // ---- regulation.bin
    static Aes NewAes() { var a = Aes.Create(); a.Mode = CipherMode.CBC; a.KeySize = 256; a.Key = Enumerable.Range(0, 32).Select(i => Convert.ToByte(KEY.Substring(2 * i, 2), 16)).ToArray(); return a; }
    static byte[] Decrypt(byte[] b, string name) { if (b.Length < 32 || b.Length % 16 != 0) throw new WrongFile(name); using (var a = NewAes()) { a.Padding = PaddingMode.None; a.IV = b.Take(16).ToArray(); return a.CreateDecryptor().TransformFinalBlock(b, 16, b.Length - 16); } }
    static byte[] Encrypt(byte[] b)
    {
        int pad = (b.Length + 15 & ~15) + 16; byte[] p = new byte[pad]; Array.Copy(b, p, b.Length); for (int i = pad - 16; i < pad; i++) p[i] = 16;
        using (var a = NewAes()) { a.Padding = PaddingMode.None; a.IV = new byte[16]; return new byte[16].Concat(a.CreateEncryptor().TransformFinalBlock(p, 0, p.Length)).ToArray(); }
    }
    // ---- file archive (BND4): swap one file, everything else stays
    static byte[] Swap(byte[] b, string inner, string name, Func<byte[], byte[]> edit)
    {
        if (Encoding.ASCII.GetString(b, 0, 4) != "BND4" || BitConverter.ToInt64(b, 0x20) != 0x24) throw new WrongFile(name);
        int n = BitConverter.ToInt32(b, 0xC), hit = -1; var data = new byte[n][]; long start = long.MaxValue;
        for (int i = 0; i < n; i++)
        {
            int h = 0x40 + 0x24 * i, q = BitConverter.ToInt32(b, h + 0x20), e = q; long size = BitConverter.ToInt64(b, h + 8), off = BitConverter.ToUInt32(b, h + 0x18);
            while (b[e] != 0 || b[e + 1] != 0) e += 2; string s = Encoding.Unicode.GetString(b, q, e - q);
            if (s.EndsWith("\\" + inner, StringComparison.OrdinalIgnoreCase) || s.Equals(inner, StringComparison.OrdinalIgnoreCase)) { if (hit >= 0) throw new WrongFile(name); hit = i; }
            data[i] = new byte[size]; Array.Copy(b, off, data[i], 0, size); if (size > 0) start = Math.Min(start, off);
        }
        if (hit < 0) throw new WrongFile(name); data[hit] = edit(data[hit]);
        using (var m = new MemoryStream())
        {
            byte[] head = b.Take((int)start).ToArray(); m.Write(head, 0, head.Length);
            for (int i = 0; i < n; i++)
            {
                if (data[i].Length > 0) while (m.Position % 16 != 0) m.WriteByte(0);
                int h = 0x40 + 0x24 * i; Put(head, h + 8, data[i].Length, 8); Put(head, h + 0x10, data[i].Length, 8); Put(head, h + 0x18, m.Position, 4); m.Write(data[i], 0, data[i].Length);
            }
            byte[] r = m.ToArray(); Array.Copy(head, r, head.Length); return r;
        }
    }
    // ---- our additions: either "copy these parts of the original, put this in between", or new lines of text
    static byte[] Delta(byte[] src, string key, string name)
    {
        using (var r = new BinaryReader(new MemoryStream(patch[key])))
        {
            string a = BitConverter.ToString(r.ReadBytes(32)).Replace("-", ""), z = BitConverter.ToString(r.ReadBytes(32)).Replace("-", ""); if (Sha(src) != a) throw new WrongFile(name);
            byte[] d = new byte[r.ReadInt32()]; int p = 0;
            while (p < d.Length) { int lit = r.ReadInt32(); r.Read(d, p, lit); p += lit; int off = r.ReadInt32(), len = r.ReadInt32(); Array.Copy(src, off, d, p, len); p += len; }
            if (Sha(d) != z) throw new Exception("delta " + key); return d;
        }
    }
    static byte[] AddTexts(byte[] f, string key, string name)
    {
        if (f.Length < 0x28 || f[2] != 2 || f[1] != 0) throw new WrongFile(name);
        var T = new SortedDictionary<int, string>(); int groups = BitConverter.ToInt32(f, 0xC); long table = BitConverter.ToInt64(f, 0x18);
        for (int g = 0; g < groups; g++)
        {
            int o = 0x28 + 16 * g, ix = BitConverter.ToInt32(f, o), a = BitConverter.ToInt32(f, o + 4), z = BitConverter.ToInt32(f, o + 8);
            for (int id = a; id <= z; id++) { int s = (int)BitConverter.ToInt64(f, (int)table + 8 * (ix + id - a)), e = s; if (s == 0) { T[id] = null; continue; } while (f[e] != 0 || f[e + 1] != 0) e += 2; T[id] = Encoding.Unicode.GetString(f, s, e - s); }
        }
        using (var r = new BinaryReader(new MemoryStream(patch[key]), Encoding.UTF8)) for (int n = r.ReadInt32(); n > 0; n--) { int id = r.ReadInt32(); T[id] = Encoding.UTF8.GetString(r.ReadBytes(r.ReadInt32())); }
        var runs = new List<int[]>(); int at = 0; foreach (int id in T.Keys) { if (runs.Count > 0 && runs[runs.Count - 1][2] == id - 1) runs[runs.Count - 1][2] = id; else runs.Add(new[] { at, id, id }); at++; }
        using (var m = new MemoryStream()) using (var w = new BinaryWriter(m))
        {
            w.Write(f, 0, 0x28); foreach (var g in runs) { w.Write(g[0]); w.Write(g[1]); w.Write(g[2]); w.Write(0); }
            long tab = m.Position; w.Write(new byte[8 * T.Count]); var off = new List<long>();
            foreach (string s in T.Values) { if (s == null) { off.Add(0); continue; } off.Add(m.Position); w.Write(Encoding.Unicode.GetBytes(s + "\0")); }
            m.Position = tab; foreach (long o in off) w.Write(o); m.Position = 4; w.Write((int)m.Length); m.Position = 0xC; w.Write(runs.Count); w.Write(T.Count); m.Position = 0x18; w.Write(tab); return m.ToArray();
        }
    }
    static byte[] Dcx(byte[] file, string name, Func<byte[], byte[]> edit) { return Pack(file, edit(Unpack(file, name))); }

    public static readonly string[] Files = { @"regulation.bin", @"event\common.emevd.dcx", @"script\talk\m00_00_00_00.talkesdbnd.dcx", @"menu\02_120_worldmap.gfx", @"msg\zhocn\item_dlc02.msgbnd.dcx", @"msg\zhocn\menu_dlc02.msgbnd.dcx" };
    public static byte[] Make(string n, byte[] file)
    {
        switch (Array.IndexOf(Files, n))
        {
            case 0: return Encrypt(Dcx(Decrypt(file, n), n, b => Swap(b, "WorldMapPointParam.param", n, f => Delta(f, "param", n))));
            case 1: return Dcx(file, n, b => Delta(b, "event", n));
            case 2: return Dcx(file, n, b => Swap(b, "t000001000.esd", n, f => Delta(f, "talk", n)));
            case 3: return Delta(file, "map", n);
            case 4: return Dcx(file, n, b => Swap(b, "PlaceName.fmg", n, f => AddTexts(f, "place", n)));
            case 5: return Dcx(file, n, b => Swap(b, "EventTextForTalk.fmg", n, f => AddTexts(f, "menu", n)));
        }
        throw new ArgumentException(n);
    }
}
