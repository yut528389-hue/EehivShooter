using UnityEngine;
using UnityEngine.UI;
using UnityEngine.EventSystems;

public class GameBootstrap : MonoBehaviour
{
    public static GameBootstrap Instance;
    public FPSController player;
    public BotAI bot;
    public Text statusText;
    public int selectedMap;

    void Awake() { Instance = this; }
    void Start()
    {
        Application.targetFrameRate = 60;
        Screen.orientation = ScreenOrientation.LandscapeLeft;
        BuildWorld();
        BuildHud();
    }

    void BuildWorld()
    {
        RenderSettings.ambientLight = new Color(.55f, .58f, .63f);
        var sun = new GameObject("Sun").AddComponent<Light>();
        sun.type = LightType.Directional; sun.intensity = 1.15f; sun.transform.rotation = Quaternion.Euler(48,-32,0);
        Color floor = new Color(.22f,.34f,.27f);
        Color wall = new Color(.34f,.39f,.42f);
        if (selectedMap == 1) { floor = new Color(.56f,.40f,.23f); wall = new Color(.63f,.49f,.31f); }
        if (selectedMap == 2) { floor = new Color(.08f,.12f,.18f); wall = new Color(.17f,.22f,.32f); RenderSettings.ambientLight = new Color(.28f,.33f,.48f); }
        CreateBlock("Ground", new Vector3(0,-.5f,0), new Vector3(32,1,32), floor);
        CreateBlock("North wall", new Vector3(0,1,16), new Vector3(32,3,1), wall);
        CreateBlock("South wall", new Vector3(0,1,-16), new Vector3(32,3,1), wall);
        CreateBlock("East wall", new Vector3(16,1,0), new Vector3(1,3,32), wall);
        CreateBlock("West wall", new Vector3(-16,1,0), new Vector3(1,3,32), wall);
        CreateBlock("Cover A", new Vector3(-4,.8f,1), new Vector3(3,1.6f,2), wall);
        CreateBlock("Cover B", new Vector3(4,.8f,-4), new Vector3(3,1.6f,2), wall);
        CreateBlock("Center crate", new Vector3(0,.6f,-8), new Vector3(4,1.2f,2), wall);
        var playerObject = new GameObject("Player");
        playerObject.transform.position = new Vector3(0,0,10);
        player = playerObject.AddComponent<FPSController>();
        var botObject = GameObject.CreatePrimitive(PrimitiveType.Capsule);
        botObject.name = "Eehiv";
        botObject.transform.position = new Vector3(0,1,-8);
        botObject.GetComponent<Renderer>().material.color = new Color(.75f,.19f,.15f);
        bot = botObject.AddComponent<BotAI>();
        bot.target = player.transform;
    }

    void CreateBlock(string name, Vector3 pos, Vector3 scale, Color color)
    {
        var o = GameObject.CreatePrimitive(PrimitiveType.Cube);
        o.name = name; o.transform.position = pos; o.transform.localScale = scale;
        o.GetComponent<Renderer>().material.color = color;
    }

    void BuildHud()
    {
        if (FindObjectOfType<EventSystem>() == null) new GameObject("EventSystem", typeof(EventSystem), typeof(StandaloneInputModule));
        var canvasObject = new GameObject("Mobile HUD", typeof(Canvas), typeof(CanvasScaler), typeof(GraphicRaycaster));
        var canvas = canvasObject.GetComponent<Canvas>(); canvas.renderMode = RenderMode.ScreenSpaceOverlay;
        var scaler = canvasObject.GetComponent<CanvasScaler>(); scaler.uiScaleMode = CanvasScaler.ScaleMode.ScaleWithScreenSize; scaler.referenceResolution = new Vector2(1920,1080);
        statusText = MakeText(canvas.transform,"EEHIV  |  HEALTH 100",new Vector2(.5f,.94f),new Vector2(500,60),26);
        MakeButton(canvas.transform,"FIRE",new Vector2(.89f,.23f),new Vector2(170,170),()=>player.Fire());
        MakeButton(canvas.transform,"JUMP",new Vector2(.76f,.40f),new Vector2(125,90),()=>player.Jump());
        MakeButton(canvas.transform,"RELOAD",new Vector2(.89f,.46f),new Vector2(140,75),()=>player.Reload());
        MakeButton(canvas.transform,"MAP",new Vector2(.10f,.92f),new Vector2(120,60),()=>statusText.text="MAP: TRAINING ARENA");
    }

    Text MakeText(Transform parent,string value,Vector2 anchor,Vector2 size,int font)
    {
        var go=new GameObject("Status",typeof(RectTransform),typeof(Text));go.transform.SetParent(parent,false);
        var rt=go.GetComponent<RectTransform>();rt.anchorMin=rt.anchorMax=anchor;rt.anchoredPosition=Vector2.zero;rt.sizeDelta=size;
        var t=go.GetComponent<Text>();t.text=value;t.font=Resources.GetBuiltinResource<Font>("Arial.ttf");t.fontSize=font;t.alignment=TextAnchor.MiddleCenter;t.color=Color.white;return t;
    }

    void MakeButton(Transform parent,string label,Vector2 anchor,Vector2 size,UnityEngine.Events.UnityAction action)
    {
        var go=new GameObject(label,typeof(RectTransform),typeof(Image),typeof(Button));go.transform.SetParent(parent,false);
        var rt=go.GetComponent<RectTransform>();rt.anchorMin=rt.anchorMax=anchor;rt.anchoredPosition=Vector2.zero;rt.sizeDelta=size;
        go.GetComponent<Image>().color=new Color(.06f,.10f,.16f,.72f);
        go.GetComponent<Button>().onClick.AddListener(action);
        var text=MakeText(go.transform,label, new Vector2(.5f,.5f),size,24);
    }

    void Update()
    {
        if(statusText && player && bot) statusText.text="YOU  "+player.health.ToString("0")+"     |     EEHIV  "+bot.health.ToString("0");
    }
}
