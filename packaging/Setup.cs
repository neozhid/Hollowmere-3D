using System;
using System.Reflection;
using System.IO;
using System.IO.Compression;
using System.Collections.Generic;
using System.Drawing;
using System.Diagnostics;
using System.Windows.Forms;
using System.ComponentModel;
using System.Runtime.InteropServices;
using System.Runtime.InteropServices.ComTypes;
[assembly: AssemblyTitle("Hollowmere • Встановлення")]
[assembly: AssemblyProduct("Hollowmere")]
[assembly: AssemblyVersion(Release.Version+".0.0")]

static class Bundle {
    public const string Edition=Release.Version;
    public static string Root=Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),"Programs","Hollowmere",Edition);
    public static readonly string[] Files={"Hollowmere.exe","Hollowmere.ico","Game/Hollowmere.exe","Game/Hollowmere.pck","GODOT_LICENSE.txt","START_UA.txt","PROJECT_STATUS.md"};
    public static string Game {get{return Path.Combine(Root,"Hollowmere.exe");}}
    public static bool Exists {
        get {
            foreach(string key in Files) if(!File.Exists(Path.Combine(Root,key))) return false;
            return true;
        }
    }
    public static void Unpack(string target, Action<int> progress) {
        if(Directory.Exists(target)) throw new IOException("Ця папка вже існує. Вибери інше розташування.");
        string stage=target+".new-"+Guid.NewGuid().ToString("N");
        var names=new HashSet<string>(Files,StringComparer.Ordinal);
        Directory.CreateDirectory(stage);
        try {
            using(var stream=Assembly.GetExecutingAssembly().GetManifestResourceStream("game.zip"))
            using(var zip=new ZipArchive(stream,ZipArchiveMode.Read)) {
                long total=0,done=0;
                foreach(var src in zip.Entries) total+=src.Length;
                byte[] chunk=new byte[131072];
                int pct=0;
                foreach(var src in zip.Entries) {
                    if(!names.Remove(src.FullName)) throw new InvalidDataException("Невідомий файл у пакеті.");
                    var dst=Path.Combine(stage,src.FullName);
                    Directory.CreateDirectory(Path.GetDirectoryName(dst));
                    using(var input=src.Open())
                    using(var output=new FileStream(dst, FileMode.CreateNew,FileAccess.Write,FileShare.None)) {
                        int n;
                        while((n=input.Read(chunk,0,chunk.Length))>0){
                            output.Write(chunk,0,n);
                            done+=n;
                            int next=(int)(done*100/total);
                            if(next>pct) {progress(next);pct=next;}
                        }
                        if(output.Length!=src.Length) throw new InvalidDataException("Неповний файл.");
                    }
                }
                if(names.Count!=0) throw new InvalidDataException("Неповний пакет.");
            }
            Directory.Move(stage,target);
        } catch {
            foreach(string name in Files) {var path=Path.Combine(stage,name);if(File.Exists(path)) File.Delete(path);}
            if(Directory.Exists(Path.Combine(stage,"Game"))) Directory.Delete(Path.Combine(stage,"Game"));
            if(Directory.Exists(stage)) Directory.Delete(stage);
            throw;
        }
    }
    [ComImport, Guid("00021401-0000-0000-C000-000000000046")] class LinkObject {}
    [ComImport, InterfaceType(ComInterfaceType.InterfaceIsIUnknown), Guid("000214F9-0000-0000-C000-000000000046")]
    interface IShellLink {
        void GetPath(IntPtr file,int max,IntPtr data,int flags);
        void GetIDList(out IntPtr data);
        void SetIDList(IntPtr data);
        void GetDescription(IntPtr buffer,int max);
        void SetDescription([MarshalAs(UnmanagedType.LPWStr)]string text);
        void GetWorkingDirectory(IntPtr buffer,int max);
        void SetWorkingDirectory([MarshalAs(UnmanagedType.LPWStr)]string directory);
        void GetArguments(IntPtr buffer,int max);
        void SetArguments([MarshalAs(UnmanagedType.LPWStr)]string args);
        void GetHotkey(out short key);
        void SetHotkey(short key);
        void GetShowCmd(out int cmd);
        void SetShowCmd(int cmd);
        void GetIconLocation(IntPtr buffer,int max,out int index);
        void SetIconLocation([MarshalAs(UnmanagedType.LPWStr)]string icon,int index);
        void SetRelativePath([MarshalAs(UnmanagedType.LPWStr)]string file,int reserved);
        void Resolve(IntPtr hwnd,int flags);
        void SetPath([MarshalAs(UnmanagedType.LPWStr)]string file);
    }
    public static string Link(string folder,string root) {
        Directory.CreateDirectory(folder);
        var p=Path.Combine(folder,"Hollowmere "+Edition+".lnk");
        if(File.Exists(p)) throw new IOException("Ярлик для цієї версії вже існує.");
        var obj=(IShellLink)new LinkObject();
        try {
            obj.SetPath(Path.Combine(root,"Hollowmere.exe"));
            obj.SetWorkingDirectory(root);
            obj.SetDescription("Hollowmere "+Release.Version);
            obj.SetIconLocation(Path.Combine(root,"Hollowmere.ico"),0);
            ((IPersistFile)obj).Save(p,true);
        } finally { Marshal.FinalReleaseComObject(obj); }
        return p;
    }

    [STAThread] public static int Main(string[] args) {
        if(args.Length==1 && args[0]=="--verify") {
            // Sandboxed packaging check, never touches the actual Desktop.
            var test=Path.Combine(AppDomain.CurrentDomain.BaseDirectory,"check-"+Guid.NewGuid().ToString("N"));
            var journal=Path.Combine(AppDomain.CurrentDomain.BaseDirectory,"verification.txt");
            try {
                Root=Path.Combine(test,"Hollowmere");
                Unpack(Root,delegate(int n){});
                var shortcut=Link(Path.Combine(test,"Desktop"),Root);
                if(!Exists || new FileInfo(shortcut).Length<40) throw new InvalidDataException();
                File.WriteAllText(journal,Root);
                return 0;
            } catch(Exception ex){File.WriteAllText(journal,ex.ToString());return 2;}
        }
        Application.EnableVisualStyles();
        Application.SetCompatibleTextRenderingDefault(false);
        Application.Run(new Wizard());
        return 0;
    }
}
class Wizard:Form {
    Color dark=Color.FromArgb(9,23,30), teal=Color.FromArgb(133,228,208), paper=Color.FromArgb(248,239,218);
    Label title, location, state;
    CheckBox shortcut;
    Button go, choose;
    ProgressBar meter;
    bool ready, busy;
    Image crest;
    Label Print(string s,int y,int height,int size,Color color) {
        var t=new Label { Text=s,Left=34,Top=y,Width=595,Height=height,ForeColor=color,BackColor=Color.Transparent,Font=new Font("Segoe UI",size,FontStyle.Regular,GraphicsUnit.Pixel) };
        Controls.Add(t);return t;
    }
    Button Btn(string s,int x,int y,int width,bool main) {
        var b=new Button{Text=s,Location=new Point(x,y),Size=new Size(width,44),FlatStyle=FlatStyle.Flat,BackColor=main?teal:Color.FromArgb(26,51,58),ForeColor=main?dark:paper,Font=new Font("Segoe UI",16,FontStyle.Bold,GraphicsUnit.Pixel),Cursor=Cursors.Hand};
        b.FlatAppearance.BorderSize=0;Controls.Add(b);return b;
    }
    public Wizard(){
        AutoScaleMode=AutoScaleMode.None;
        Text="Hollowmere  •  "+Release.Version;
        ClientSize=new Size(660,440);
        BackColor=dark;ForeColor=paper;
        DoubleBuffered=true;MaximizeBox=false;FormBorderStyle=FormBorderStyle.FixedSingle;StartPosition=FormStartPosition.CenterScreen;
        Icon=Icon.ExtractAssociatedIcon(Application.ExecutablePath);
        using(var stream=Assembly.GetExecutingAssembly().GetManifestResourceStream("crest.png"))
        using(var image=Image.FromStream(stream)) crest=new Bitmap(image);
        Print("П І Д З Е М Н І   К О Р О Л І В С Т В А       /       "+Release.Version,25,22,13,Color.FromArgb(242,199,127));
        title=Print("Hollowmere",49,68,49,paper);
        title.Font=new Font("Georgia",48,GraphicsUnit.Pixel);
        Print("Встановлення для Windows  •  64 біти",118,30,17,teal);
        Print("Папка гри",189,23,15,teal);
        location=Print("",214,49,15,paper);
        shortcut=new CheckBox{Left=34,Top=261,Width=570,Height=32,Text="  Створити ярлик на робочому столі",Checked=true,Font=new Font("Segoe UI",16,GraphicsUnit.Pixel)};
        Controls.Add(shortcut);
        meter=new ProgressBar{Left=35,Top=300,Width=590,Height=6,Visible=false};
        Controls.Add(meter);
        state=Print("",316,47,14,Color.FromArgb(181,203,204));
        choose=Btn("Інша папка",35,368,160,false);
        go=Btn("Встановити",415,368,210,true);
        choose.Click+=(s,e)=>{
            using(var picker=new FolderBrowserDialog()){
                picker.Description="Вибери батьківську папку для Hollowmere "+Release.Version;
                if(picker.ShowDialog()==DialogResult.OK) {
                    Bundle.Root=Path.Combine(picker.SelectedPath,"Hollowmere",Release.Version);
                    RefreshState();
                }
            }
        };
        go.Click+=(s,e)=>{if(ready) Launch();else BeginInstall();};
        FormClosing+=(s,e)=>{if(busy)e.Cancel=true;};
        RefreshState();
    }
    protected override void OnPaint(PaintEventArgs e) {
        base.OnPaint(e);
        var g=e.Graphics;
        using(var f=new System.Drawing.Drawing2D.LinearGradientBrush(new Point(0,0),new Point(660,160),dark,Color.FromArgb(27,83,77)))g.FillRectangle(f,0,0,660,172);
        var rnd=new Random(301);
        using(var f=new SolidBrush(Color.FromArgb(159,245,214)))for(int i=0;i<40;i++)g.FillEllipse(f,rnd.Next(360,660),rnd.Next(8,160),2,2);
        using(var f=new SolidBrush(Color.FromArgb(14,49,53)))g.FillPolygon(f,new Point[]{new Point(347,173),new Point(476,85),new Point(515,120),new Point(630,51),new Point(660,64),new Point(660,173)});
        using(var f=new SolidBrush(dark))g.FillPolygon(f,new Point[]{new Point(299,173),new Point(415,120),new Point(466,147),new Point(517,105),new Point(538,114),new Point(565,124),new Point(660,85),new Point(660,173)});
        g.InterpolationMode=System.Drawing.Drawing2D.InterpolationMode.HighQualityBicubic;
        if(crest!=null)g.DrawImage(crest,505,27,83,83);
    }
    void RefreshState() {
        ready=Bundle.Exists;
        location.Text=Bundle.Root;
        shortcut.Visible=!ready;
        go.Text=ready?"Запустити гру":"Встановити";
        state.Text=ready?"Гра вже встановлена. Можна грати офлайн.":"Потрібно близько 180 МБ. Попередні збереження залишаться доступними.";
    }
    void Launch(){
        try{Process.Start(new ProcessStartInfo(Bundle.Game){WorkingDirectory=Bundle.Root});Close();}
        catch(Exception e){MessageBox.Show(this,e.Message,"Hollowmere");}
    }
    void BeginInstall() {
        if(Directory.Exists(Bundle.Root)){state.Text="Ця папка вже існує. Вибери інше розташування.";return;}
        busy=true;go.Enabled=choose.Enabled=shortcut.Enabled=false;meter.Visible=true;state.Text="Розпаковую гру…";
        var worker=new BackgroundWorker{WorkerReportsProgress=true};
        worker.DoWork+=(s,e)=>Bundle.Unpack(Bundle.Root,n=>worker.ReportProgress(n));
        worker.ProgressChanged+=(s,e)=>meter.Value=e.ProgressPercentage;
        worker.RunWorkerCompleted+=(s,e)=>{
            busy=false;go.Enabled=choose.Enabled=shortcut.Enabled=true;
            if(e.Error!=null){state.Text=e.Error.Message;meter.Visible=false;return;}
            string note="Готово. Гру можна запускати без інтернету.";
            if(shortcut.Checked)try{Bundle.Link(Environment.GetFolderPath(Environment.SpecialFolder.DesktopDirectory),Bundle.Root);}
            catch(Exception err){note="Гру встановлено. Не вдалося створити ярлик. "+err.Message;}
            RefreshState();state.Text=note;
        };
        worker.RunWorkerAsync();
    }
}
