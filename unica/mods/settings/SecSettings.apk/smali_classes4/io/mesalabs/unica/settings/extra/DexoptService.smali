.class public Lio/mesalabs/unica/settings/extra/DexoptService;
.super Landroid/app/Service;
.source "DexoptService.java"

# interfaces
.implements Ljava/lang/Runnable;


# static fields
.field private static final CHANNEL:Ljava/lang/String; = "unica_dexopt"

.field private static final ID:I = 0x64786f

.field private static final TAG:Ljava/lang/String; = "DexoptService"

.field public static volatile sListener:Ljava/lang/Runnable;

.field private static volatile sStatus:Ljava/lang/String;


# instance fields
.field private mRunning:Z


# direct methods
.method public constructor <init>()V
    .locals 0

    invoke-direct {p0}, Landroid/app/Service;-><init>()V

    return-void
.end method

.method private getNotification(Ljava/lang/String;II)Landroid/app/Notification;
    .locals 5

    new-instance v0, Landroid/content/Intent;

    invoke-direct {v0}, Landroid/content/Intent;-><init>()V

    const-string v1, "com.android.settings.Settings$UnicaExtraSettingsActivity"

    invoke-virtual {v0, p0, v1}, Landroid/content/Intent;->setClassName(Landroid/content/Context;Ljava/lang/String;)Landroid/content/Intent;

    move-result-object v0

    new-instance v1, Landroid/app/Notification$Builder;

    const-string v2, "unica_dexopt"

    invoke-direct {v1, p0, v2}, Landroid/app/Notification$Builder;-><init>(Landroid/content/Context;Ljava/lang/String;)V

    const v2, 0x108007d

    invoke-virtual {v1, v2}, Landroid/app/Notification$Builder;->setSmallIcon(I)Landroid/app/Notification$Builder;

    move-result-object v1

    const/4 v2, 0x0

    new-array v3, v2, [Ljava/lang/Object;

    const-string v4, "unica_dexopt_title"

    invoke-static {p0, v4, v3}, Lio/mesalabs/unica/settings/extra/DexoptService;->getString(Landroid/content/Context;Ljava/lang/String;[Ljava/lang/Object;)Ljava/lang/String;

    move-result-object v3

    invoke-virtual {v1, v3}, Landroid/app/Notification$Builder;->setContentTitle(Ljava/lang/CharSequence;)Landroid/app/Notification$Builder;

    move-result-object v1

    invoke-virtual {v1, p1}, Landroid/app/Notification$Builder;->setContentText(Ljava/lang/CharSequence;)Landroid/app/Notification$Builder;

    move-result-object p1

    const/high16 v1, 0x4000000

    invoke-static {p0, v2, v0, v1}, Landroid/app/PendingIntent;->getActivity(Landroid/content/Context;ILandroid/content/Intent;I)Landroid/app/PendingIntent;

    move-result-object p0

    invoke-virtual {p1, p0}, Landroid/app/Notification$Builder;->setContentIntent(Landroid/app/PendingIntent;)Landroid/app/Notification$Builder;

    move-result-object p0

    const/4 p1, 0x1

    invoke-virtual {p0, p1}, Landroid/app/Notification$Builder;->setForegroundServiceBehavior(I)Landroid/app/Notification$Builder;

    move-result-object p0

    invoke-virtual {p0, p3, p2, v2}, Landroid/app/Notification$Builder;->setProgress(IIZ)Landroid/app/Notification$Builder;

    move-result-object p0

    invoke-virtual {p0, p1}, Landroid/app/Notification$Builder;->setOnlyAlertOnce(Z)Landroid/app/Notification$Builder;

    move-result-object p0

    invoke-virtual {p0, p1}, Landroid/app/Notification$Builder;->setAutoCancel(Z)Landroid/app/Notification$Builder;

    move-result-object p0

    invoke-virtual {p0}, Landroid/app/Notification$Builder;->build()Landroid/app/Notification;

    move-result-object p0

    return-object p0
.end method

.method private getPackages()Ljava/util/List;
    .locals 4
    .annotation system Ldalvik/annotation/Signature;
        value = {
            "()",
            "Ljava/util/List<",
            "Ljava/lang/String;",
            ">;"
        }
    .end annotation

    new-instance v0, Ljava/util/ArrayList;

    invoke-direct {v0}, Ljava/util/ArrayList;-><init>()V

    invoke-virtual {p0}, Lio/mesalabs/unica/settings/extra/DexoptService;->getPackageManager()Landroid/content/pm/PackageManager;

    move-result-object p0

    const/4 v1, 0x0

    invoke-virtual {p0, v1}, Landroid/content/pm/PackageManager;->getInstalledApplications(I)Ljava/util/List;

    move-result-object p0

    invoke-interface {p0}, Ljava/util/List;->iterator()Ljava/util/Iterator;

    move-result-object p0

    :goto_12
    invoke-interface {p0}, Ljava/util/Iterator;->hasNext()Z

    move-result v2

    if-eqz v2, :cond_3a

    invoke-interface {p0}, Ljava/util/Iterator;->next()Ljava/lang/Object;

    move-result-object v2

    check-cast v2, Landroid/content/pm/ApplicationInfo;

    iget v3, v2, Landroid/content/pm/ApplicationInfo;->flags:I

    and-int/lit8 v3, v3, 0x4

    if-nez v3, :cond_25

    goto :goto_12

    :cond_25
    iget v3, v2, Landroid/content/pm/ApplicationInfo;->flags:I

    and-int/lit8 v3, v3, 0x1

    if-nez v3, :cond_34

    add-int/lit8 v3, v1, 0x1

    iget-object v2, v2, Landroid/content/pm/ApplicationInfo;->packageName:Ljava/lang/String;

    invoke-interface {v0, v1, v2}, Ljava/util/List;->add(ILjava/lang/Object;)V

    move v1, v3

    goto :goto_12

    :cond_34
    iget-object v2, v2, Landroid/content/pm/ApplicationInfo;->packageName:Ljava/lang/String;

    invoke-interface {v0, v2}, Ljava/util/List;->add(Ljava/lang/Object;)Z

    goto :goto_12

    :cond_3a
    return-object v0
.end method

.method public static getStatus(Landroid/content/Context;)Ljava/lang/String;
    .locals 2

    sget-object v0, Lio/mesalabs/unica/settings/extra/DexoptService;->sStatus:Ljava/lang/String;

    if-eqz v0, :cond_5

    goto :goto_e

    :cond_5
    const/4 v0, 0x0

    new-array v0, v0, [Ljava/lang/Object;

    const-string v1, "unica_dexopt_summary"

    invoke-static {p0, v1, v0}, Lio/mesalabs/unica/settings/extra/DexoptService;->getString(Landroid/content/Context;Ljava/lang/String;[Ljava/lang/Object;)Ljava/lang/String;

    move-result-object v0

    :goto_e
    return-object v0
.end method

.method private static varargs getString(Landroid/content/Context;Ljava/lang/String;[Ljava/lang/Object;)Ljava/lang/String;
    .locals 1

    const-string v0, "string"

    invoke-static {v0, p1}, Lio/mesalabs/unica/utils/Utils;->getResourceId(Ljava/lang/String;Ljava/lang/String;)I

    move-result p1

    invoke-virtual {p0, p1, p2}, Landroid/content/Context;->getString(I[Ljava/lang/Object;)Ljava/lang/String;

    move-result-object p0

    return-object p0
.end method

.method private isReady(I)Z
    .locals 3

    new-instance v0, Landroid/content/IntentFilter;

    const-string v1, "android.intent.action.BATTERY_CHANGED"

    invoke-direct {v0, v1}, Landroid/content/IntentFilter;-><init>(Ljava/lang/String;)V

    const/4 v1, 0x0

    invoke-virtual {p0, v1, v0}, Lio/mesalabs/unica/settings/extra/DexoptService;->registerReceiver(Landroid/content/BroadcastReceiver;Landroid/content/IntentFilter;)Landroid/content/Intent;

    move-result-object p0

    if-eqz p0, :cond_23

    const-string v0, "level"

    const/16 v1, 0x64

    invoke-virtual {p0, v0, v1}, Landroid/content/Intent;->getIntExtra(Ljava/lang/String;I)I

    move-result v0

    const/16 v1, 0x14

    const/4 v2, 0x0

    if-lt v0, v1, :cond_24

    const-string v0, "temperature"

    invoke-virtual {p0, v0, v2}, Landroid/content/Intent;->getIntExtra(Ljava/lang/String;I)I

    move-result p0

    if-ge p0, p1, :cond_24

    :cond_23
    const/4 v2, 0x1

    :cond_24
    return v2
.end method

.method private static setStatus(Ljava/lang/String;)V
    .locals 2

    sput-object p0, Lio/mesalabs/unica/settings/extra/DexoptService;->sStatus:Ljava/lang/String;

    sget-object p0, Lio/mesalabs/unica/settings/extra/DexoptService;->sListener:Ljava/lang/Runnable;

    if-eqz p0, :cond_12

    new-instance v0, Landroid/os/Handler;

    invoke-static {}, Landroid/os/Looper;->getMainLooper()Landroid/os/Looper;

    move-result-object v1

    invoke-direct {v0, v1}, Landroid/os/Handler;-><init>(Landroid/os/Looper;)V

    invoke-virtual {v0, p0}, Landroid/os/Handler;->post(Ljava/lang/Runnable;)Z

    :cond_12
    return-void
.end method

.method private update(Ljava/lang/String;II)V
    .locals 2

    new-instance v0, Ljava/lang/StringBuilder;

    invoke-direct {v0}, Ljava/lang/StringBuilder;-><init>()V

    invoke-virtual {v0, p2}, Ljava/lang/StringBuilder;->append(I)Ljava/lang/StringBuilder;

    const-string v1, "/"

    invoke-virtual {v0, v1}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    invoke-virtual {v0, p3}, Ljava/lang/StringBuilder;->append(I)Ljava/lang/StringBuilder;

    invoke-virtual {v0}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;

    move-result-object v0

    filled-new-array {v0}, [Ljava/lang/Object;

    move-result-object v0

    invoke-static {p0, p1, v0}, Lio/mesalabs/unica/settings/extra/DexoptService;->getString(Landroid/content/Context;Ljava/lang/String;[Ljava/lang/Object;)Ljava/lang/String;

    move-result-object p1

    invoke-static {p1}, Lio/mesalabs/unica/settings/extra/DexoptService;->setStatus(Ljava/lang/String;)V

    const-class v0, Landroid/app/NotificationManager;

    invoke-virtual {p0, v0}, Lio/mesalabs/unica/settings/extra/DexoptService;->getSystemService(Ljava/lang/Class;)Ljava/lang/Object;

    move-result-object v0

    check-cast v0, Landroid/app/NotificationManager;

    const v1, 0x64786f

    invoke-direct {p0, p1, p2, p3}, Lio/mesalabs/unica/settings/extra/DexoptService;->getNotification(Ljava/lang/String;II)Landroid/app/Notification;

    move-result-object p0

    invoke-virtual {v0, v1, p0}, Landroid/app/NotificationManager;->notify(ILandroid/app/Notification;)V

    return-void
.end method


# virtual methods
.method public onBind(Landroid/content/Intent;)Landroid/os/IBinder;
    .locals 0

    const/4 p0, 0x0

    return-object p0
.end method

.method public onStartCommand(Landroid/content/Intent;II)I
    .locals 3

    iget-boolean p1, p0, Lio/mesalabs/unica/settings/extra/DexoptService;->mRunning:Z

    const/4 p2, 0x2

    if-nez p1, :cond_3a

    const/4 p1, 0x1

    iput-boolean p1, p0, Lio/mesalabs/unica/settings/extra/DexoptService;->mRunning:Z

    const-class p1, Landroid/app/NotificationManager;

    invoke-virtual {p0, p1}, Lio/mesalabs/unica/settings/extra/DexoptService;->getSystemService(Ljava/lang/Class;)Ljava/lang/Object;

    move-result-object p1

    check-cast p1, Landroid/app/NotificationManager;

    new-instance p3, Landroid/app/NotificationChannel;

    const-string v0, "unica_dexopt_title"

    const/4 v1, 0x0

    new-array v2, v1, [Ljava/lang/Object;

    invoke-static {p0, v0, v2}, Lio/mesalabs/unica/settings/extra/DexoptService;->getString(Landroid/content/Context;Ljava/lang/String;[Ljava/lang/Object;)Ljava/lang/String;

    move-result-object v0

    const-string v2, "unica_dexopt"

    invoke-direct {p3, v2, v0, p2}, Landroid/app/NotificationChannel;-><init>(Ljava/lang/String;Ljava/lang/CharSequence;I)V

    invoke-virtual {p1, p3}, Landroid/app/NotificationManager;->createNotificationChannel(Landroid/app/NotificationChannel;)V

    const/4 p1, 0x0

    invoke-direct {p0, p1, v1, v1}, Lio/mesalabs/unica/settings/extra/DexoptService;->getNotification(Ljava/lang/String;II)Landroid/app/Notification;

    move-result-object p1

    const/high16 p3, 0x40000000    # 2.0f

    const v0, 0x64786f

    invoke-virtual {p0, v0, p1, p3}, Lio/mesalabs/unica/settings/extra/DexoptService;->startForeground(ILandroid/app/Notification;I)V

    new-instance p1, Ljava/lang/Thread;

    const-string p3, "DexoptService"

    invoke-direct {p1, p0, p3}, Ljava/lang/Thread;-><init>(Ljava/lang/Runnable;Ljava/lang/String;)V

    invoke-virtual {p1}, Ljava/lang/Thread;->start()V

    :cond_3a
    return p2
.end method

.method public run()V
    .locals 14

    invoke-direct {p0}, Lio/mesalabs/unica/settings/extra/DexoptService;->getPackages()Ljava/util/List;

    move-result-object v0

    invoke-interface {v0}, Ljava/util/List;->size()I

    move-result v1

    const-string v2, "pm.dexopt.bg-dexopt"

    const-string v3, "speed-profile"

    invoke-static {v2, v3}, Landroid/os/SystemProperties;->get(Ljava/lang/String;Ljava/lang/String;)Ljava/lang/String;

    move-result-object v2

    const-class v3, Landroid/os/PowerManager;

    invoke-virtual {p0, v3}, Lio/mesalabs/unica/settings/extra/DexoptService;->getSystemService(Ljava/lang/Class;)Ljava/lang/Object;

    move-result-object v3

    check-cast v3, Landroid/os/PowerManager;

    const/4 v4, 0x1

    const-string v11, "DexoptService"

    invoke-virtual {v3, v4, v11}, Landroid/os/PowerManager;->newWakeLock(ILjava/lang/String;)Landroid/os/PowerManager$WakeLock;

    move-result-object v3

    invoke-virtual {v3}, Landroid/os/PowerManager$WakeLock;->acquire()V

    const/4 v12, 0x0

    move v13, v12

    :goto_24
    if-ge v13, v1, :cond_7a

    const/16 v4, 0x190

    invoke-direct {p0, v4}, Lio/mesalabs/unica/settings/extra/DexoptService;->isReady(I)Z

    move-result v4

    if-nez v4, :cond_47

    const-string v4, "unica_dexopt_wait"

    invoke-direct {p0, v4, v13, v1}, Lio/mesalabs/unica/settings/extra/DexoptService;->update(Ljava/lang/String;II)V

    invoke-virtual {v3}, Landroid/os/PowerManager$WakeLock;->release()V

    :goto_36
    const/16 v4, 0x17c

    invoke-direct {p0, v4}, Lio/mesalabs/unica/settings/extra/DexoptService;->isReady(I)Z

    move-result v4

    if-nez v4, :cond_44

    const-wide/16 v4, 0x7530

    :try_start_40
    invoke-static {v4, v5}, Ljava/lang/Thread;->sleep(J)V
    :try_end_43
    .catch Ljava/lang/InterruptedException; {:try_start_40 .. :try_end_43} :catch_44

    goto :goto_36

    :catch_44
    :cond_44
    invoke-virtual {v3}, Landroid/os/PowerManager$WakeLock;->acquire()V

    :cond_47
    const-string v4, "unica_dexopt_progress"

    invoke-direct {p0, v4, v13, v1}, Lio/mesalabs/unica/settings/extra/DexoptService;->update(Ljava/lang/String;II)V

    :try_start_4c
    invoke-static {}, Landroid/app/AppGlobals;->getPackageManager()Landroid/content/pm/IPackageManager;

    move-result-object v4

    invoke-interface {v0, v13}, Ljava/util/List;->get(I)Ljava/lang/Object;

    move-result-object v5

    check-cast v5, Ljava/lang/String;

    const/4 v9, 0x1

    const/4 v10, 0x0

    const/4 v6, 0x1

    const/4 v8, 0x0

    move-object v7, v2

    invoke-interface/range {v4 .. v10}, Landroid/content/pm/IPackageManager;->performDexOptMode(Ljava/lang/String;ZLjava/lang/String;ZZLjava/lang/String;)Z
    :try_end_5e
    .catch Ljava/lang/Exception; {:try_start_4c .. :try_end_5e} :catch_5f

    goto :goto_77

    :catch_5f
    move-exception v4

    invoke-interface {v0, v13}, Ljava/util/List;->get(I)Ljava/lang/Object;

    move-result-object v5

    check-cast v5, Ljava/lang/String;

    new-instance v6, Ljava/lang/StringBuilder;

    const-string v7, "Failed to compile "

    invoke-direct {v6, v7}, Ljava/lang/StringBuilder;-><init>(Ljava/lang/String;)V

    invoke-virtual {v6, v5}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    invoke-virtual {v6}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;

    move-result-object v5

    invoke-static {v11, v5, v4}, Landroid/util/Log;->w(Ljava/lang/String;Ljava/lang/String;Ljava/lang/Throwable;)I

    :goto_77
    add-int/lit8 v13, v13, 0x1

    goto :goto_24

    :cond_7a
    invoke-virtual {v3}, Landroid/os/PowerManager$WakeLock;->release()V

    const-string v0, "unica_dexopt_done"

    new-array v1, v12, [Ljava/lang/Object;

    invoke-static {p0, v0, v1}, Lio/mesalabs/unica/settings/extra/DexoptService;->getString(Landroid/content/Context;Ljava/lang/String;[Ljava/lang/Object;)Ljava/lang/String;

    move-result-object v0

    const-string v1, "unica_dexopt_summary"

    new-array v2, v12, [Ljava/lang/Object;

    invoke-static {p0, v1, v2}, Lio/mesalabs/unica/settings/extra/DexoptService;->getString(Landroid/content/Context;Ljava/lang/String;[Ljava/lang/Object;)Ljava/lang/String;

    move-result-object v1

    new-instance v2, Ljava/lang/StringBuilder;

    invoke-direct {v2}, Ljava/lang/StringBuilder;-><init>()V

    invoke-virtual {v2, v0}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    const-string v3, " "

    invoke-virtual {v2, v3}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    invoke-virtual {v2, v1}, Ljava/lang/StringBuilder;->append(Ljava/lang/String;)Ljava/lang/StringBuilder;

    invoke-virtual {v2}, Ljava/lang/StringBuilder;->toString()Ljava/lang/String;

    move-result-object v1

    invoke-static {v1}, Lio/mesalabs/unica/settings/extra/DexoptService;->setStatus(Ljava/lang/String;)V

    const/4 v1, 0x2

    invoke-virtual {p0, v1}, Lio/mesalabs/unica/settings/extra/DexoptService;->stopForeground(I)V

    const-class v1, Landroid/app/NotificationManager;

    invoke-virtual {p0, v1}, Lio/mesalabs/unica/settings/extra/DexoptService;->getSystemService(Ljava/lang/Class;)Ljava/lang/Object;

    move-result-object v1

    check-cast v1, Landroid/app/NotificationManager;

    const v2, 0x64786f

    invoke-direct {p0, v0, v12, v12}, Lio/mesalabs/unica/settings/extra/DexoptService;->getNotification(Ljava/lang/String;II)Landroid/app/Notification;

    move-result-object v0

    invoke-virtual {v1, v2, v0}, Landroid/app/NotificationManager;->notify(ILandroid/app/Notification;)V

    invoke-virtual {p0}, Lio/mesalabs/unica/settings/extra/DexoptService;->stopSelf()V

    return-void
.end method
