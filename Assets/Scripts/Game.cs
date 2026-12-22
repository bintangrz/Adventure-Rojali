using System.Collections.Generic;
using UnityEngine;

// Seluruh dunia game dibuat lewat kode, jadi tidak perlu menata scene di Editor.
public class Game : MonoBehaviour
{
    const float Speed = 7f, JumpSpeed = 9f, Gravity = 22f, FallLimit = -10f;
    const int LevelCount = 3;
    static readonly string[] MapNames = { "Jakarta - Monas", "Jawa Tengah - Borobudur", "Jawa Timur - Gunung Bromo" };
    static readonly Color[] Sky = { new Color(0.55f, 0.8f, 0.95f), new Color(0.75f, 0.85f, 0.9f), new Color(0.98f, 0.68f, 0.5f) };
    static readonly Color[] Ground = { new Color(0.35f, 0.38f, 0.4f), new Color(0.2f, 0.5f, 0.25f), new Color(0.55f, 0.48f, 0.4f) };
    static readonly Color[] Step = { new Color(0.8f, 0.8f, 0.78f), new Color(0.45f, 0.43f, 0.4f), new Color(0.6f, 0.45f, 0.32f) };

    class Mover { public Transform t; public Vector3 origin; public float range, speed; public Vector3 delta; }

    readonly List<Mover> movers = new List<Mover>();
    readonly List<Transform> coins = new List<Transform>();
    readonly List<Transform> spinners = new List<Transform>();
    Transform level, finish, cam;
    CharacterController player;
    Material baseMat;
    Vector3 checkpoint, moveInput, joyStart, joyNow;
    float verticalSpeed, coyote, jumpBuffer;
    int levelIndex, score, levelStartScore, joyFinger = -1;
    bool won;
    Mover standingOn;

    [RuntimeInitializeOnLoadMethod(RuntimeInitializeLoadType.AfterSceneLoad)]
    static void Boot() { new GameObject("Game").AddComponent<Game>(); }

    void Start()
    {
        Application.targetFrameRate = 60;
        Screen.sleepTimeout = SleepTimeout.NeverSleep;
        baseMat = Resources.Load<Material>("Base");

        var camera = Camera.main;
        if (camera == null)
        {
            camera = new GameObject("Camera").AddComponent<Camera>();
            camera.tag = "MainCamera";
        }
        camera.clearFlags = CameraClearFlags.SolidColor;
        camera.backgroundColor = new Color(0.55f, 0.8f, 0.95f);
        cam = camera.transform;

        if (FindAnyObjectByType<Light>() == null)
        {
            var sun = new GameObject("Sun").AddComponent<Light>();
            sun.type = LightType.Directional;
            sun.transform.rotation = Quaternion.Euler(50, -30, 0);
        }

        CreatePlayer();
        LoadLevel(0);
    }

    Transform Shape(PrimitiveType type, Vector3 pos, Vector3 scale, Color color, Transform parent, bool solid)
    {
        var go = GameObject.CreatePrimitive(type);
        go.transform.SetParent(parent, false);
        go.transform.localPosition = pos;
        go.transform.localScale = scale;
        var r = go.GetComponent<Renderer>();
        if (baseMat != null) r.sharedMaterial = baseMat;
        r.material.color = color;
        if (!solid)
        {
            var c = go.GetComponent<Collider>();
            c.enabled = false;
            Destroy(c);
        }
        return go.transform;
    }

    void CreatePlayer()
    {
        var root = new GameObject("Player");
        player = root.AddComponent<CharacterController>();
        player.height = 2f;
        player.radius = 0.5f;
        Shape(PrimitiveType.Capsule, Vector3.zero, Vector3.one, new Color(0.95f, 0.45f, 0.2f), root.transform, false);
        Shape(PrimitiveType.Cube, new Vector3(0, 0.45f, 0.45f), new Vector3(0.6f, 0.2f, 0.2f), Color.black, root.transform, false);
    }

    void LoadLevel(int index)
    {
        levelIndex = index;
        levelStartScore = score;
        won = false;
        if (level != null) Destroy(level.gameObject);
        level = new GameObject("Level " + (index + 1)).transform;
        movers.Clear();
        coins.Clear();
        spinners.Clear();

        var rng = new System.Random(100 + index);
        Vector3 pos = Vector3.zero;
        Platform(pos, new Vector3(8, 1, 8), new Color(0.3f, 0.7f, 0.35f));

        int count = 10 + index * 4;
        for (int i = 1; i <= count; i++)
        {
            pos.z += 7.5f;
            pos.x = Mathf.Clamp(pos.x + rng.Next(-3, 4), -6, 6);
            pos.y += rng.Next(0, 2) * 0.6f;

            bool moving = i % 4 == 2;
            bool hazard = i % 5 == 0;
            Vector3 size = hazard ? new Vector3(8, 1, 6) : new Vector3(4.5f - index * 0.4f, 1, 4.5f);
            var p = Platform(pos, size, moving ? new Color(0.35f, 0.5f, 0.9f) : Step[index]);

            if (moving)
                movers.Add(new Mover { t = p, origin = pos, range = 2.5f, speed = 1f + index * 0.25f });
            else if (hazard)
                spinners.Add(Shape(PrimitiveType.Cube, pos + Vector3.up * 1f, new Vector3(6, 0.4f, 0.4f), Color.red, level, false));

            if (!moving)
            {
                var coin = Shape(PrimitiveType.Cylinder, pos + Vector3.up * 1.7f, new Vector3(0.8f, 0.08f, 0.8f), Color.yellow, level, false);
                coin.rotation = Quaternion.Euler(90, 0, 0);
                coins.Add(coin);
            }
        }

        pos.z += 8f;
        Platform(pos, new Vector3(8, 1, 8), new Color(0.3f, 0.7f, 0.35f));
        finish = Shape(PrimitiveType.Cube, pos + Vector3.up * 2.5f, new Vector3(1, 4, 1), new Color(1f, 0.85f, 0.1f), level, false);

        Camera.main.backgroundColor = Sky[index];
        Scenery(index, pos.z);

        checkpoint = new Vector3(0, 2, 0);
        Respawn();
    }

    // Hiasan peta: tanpa collider, hanya untuk dilihat.
    Transform Deco(PrimitiveType type, float x, float y, float z, float sx, float sy, float sz, Color color)
    {
        return Shape(type, new Vector3(x, y, z), new Vector3(sx, sy, sz), color, level, false);
    }

    void Scenery(int index, float length)
    {
        Deco(PrimitiveType.Cube, 0, -13, length / 2, 160, 1, length + 180, Ground[index]);
        float end = length + 35;
        if (index == 0) Jakarta(length, end);
        else if (index == 1) Borobudur(length, end);
        else Bromo(length, end);
    }

    void Jakarta(float length, float end)
    {
        // Gedung-gedung di kiri dan kanan jalur.
        for (int i = 0; i * 9 < length + 20; i++)
            foreach (int side in new[] { -1, 1 })
            {
                float h = 14 + (i * 7 + side + 8) % 16;
                var color = i % 2 == 0 ? new Color(0.4f, 0.55f, 0.7f) : new Color(0.7f, 0.72f, 0.75f);
                Deco(PrimitiveType.Cube, side * 19, -12 + h / 2, i * 9, 6, h, 6, color);
            }

        // Monas: pelataran, cawan, tugu, dan lidah api emas.
        var white = new Color(0.95f, 0.94f, 0.9f);
        Deco(PrimitiveType.Cube, 0, -9, end, 20, 7, 20, white);
        Deco(PrimitiveType.Cube, 0, -4, end, 9, 3, 9, white);
        Deco(PrimitiveType.Cube, 0, 8, end, 3, 21, 3, white);
        Deco(PrimitiveType.Cube, 0, 19, end, 5, 1, 5, white);
        Deco(PrimitiveType.Sphere, 0, 21.5f, end, 3, 4.5f, 3, new Color(1f, 0.75f, 0.1f));
    }

    void Borobudur(float length, float end)
    {
        var stone = new Color(0.36f, 0.34f, 0.32f);
        // Teras bertingkat dengan stupa-stupa.
        for (int tier = 0; tier < 5; tier++)
        {
            float half = 20 - tier * 3.5f, top = -9 + tier * 3;
            Deco(PrimitiveType.Cube, 0, top - 1.5f, end + 8, half * 2, 3, half * 2, stone);
            for (float x = -half + 1.5f; x <= half - 1.4f; x += 4)
                Stupa(x, top, end + 8 - half + 1.5f, 1f, stone);
        }
        Stupa(0, 6, end + 8, 3f, stone);

        for (int i = 0; i * 8 < length; i++)
            foreach (int side in new[] { -1, 1 })
                Palm(side * (13 + i % 3 * 3), i * 8);
    }

    void Stupa(float x, float y, float z, float s, Color color)
    {
        Deco(PrimitiveType.Sphere, x, y + 0.3f * s, z, 2 * s, 2.2f * s, 2 * s, color);
        Deco(PrimitiveType.Cylinder, x, y + 1.9f * s, z, 0.3f * s, 0.7f * s, 0.3f * s, color);
    }

    void Palm(float x, float z)
    {
        var leaf = new Color(0.1f, 0.6f, 0.2f);
        Deco(PrimitiveType.Cylinder, x, -7, z, 0.7f, 5.5f, 0.7f, new Color(0.45f, 0.3f, 0.15f));
        for (int i = 0; i < 3; i++)
            Deco(PrimitiveType.Sphere, x, -1.3f, z, 6, 0.4f, 1.2f, leaf).rotation = Quaternion.Euler(0, i * 60, 0);
    }

    void Bromo(float length, float end)
    {
        Volcano(0, end + 15, 20, 18, new Color(0.45f, 0.36f, 0.3f));
        Volcano(-32, end - 20, 16, 14, new Color(0.3f, 0.45f, 0.28f));
        Volcano(30, length * 0.5f, 13, 11, new Color(0.38f, 0.32f, 0.3f));
        // Asap kawah.
        for (int i = 0; i < 5; i++)
        {
            float s = 4 + i * 1.5f;
            Deco(PrimitiveType.Sphere, i * 1.2f, 8 + i * 3, end + 15, s, s * 0.8f, s, new Color(0.85f, 0.83f, 0.82f));
        }
    }

    // Gunung dibuat dari silinder yang makin kecil ke atas.
    void Volcano(float x, float z, float radius, float height, Color color)
    {
        const int layers = 8;
        float h = height / layers;
        for (int i = 0; i < layers; i++)
        {
            float d = 2 * radius * (1 - i * 0.09f);
            Deco(PrimitiveType.Cylinder, x, -12.5f + h * (i + 0.5f), z, d, h / 2, d, color * (1 - i * 0.03f));
        }
        Deco(PrimitiveType.Cylinder, x, -12.4f + height, z, radius * 0.5f, 0.1f, radius * 0.5f, new Color(0.15f, 0.1f, 0.08f));
    }

    Transform Platform(Vector3 pos, Vector3 size, Color color)
    {
        return Shape(PrimitiveType.Cube, pos, size, color, level, true);
    }

    void Respawn()
    {
        player.enabled = false;
        player.transform.SetPositionAndRotation(checkpoint, Quaternion.identity);
        player.enabled = true;
        verticalSpeed = coyote = jumpBuffer = 0;
        standingOn = null;
        cam.position = checkpoint + new Vector3(0, 6, -10);
    }

    void ReadInput()
    {
        moveInput = new Vector3(Input.GetAxisRaw("Horizontal"), 0, Input.GetAxisRaw("Vertical"));
        if (Input.GetKeyDown(KeyCode.Space)) jumpBuffer = 0.15f;

        // Sentuh: sisi kiri = joystick, sisi kanan = lompat.
        float radius = Screen.height * 0.12f;
        foreach (var touch in Input.touches)
        {
            if (touch.phase == TouchPhase.Began)
            {
                if (touch.position.x > Screen.width * 0.5f) jumpBuffer = 0.15f;
                else { joyFinger = touch.fingerId; joyStart = joyNow = touch.position; }
            }
            if (touch.fingerId == joyFinger)
            {
                joyNow = touch.position;
                Vector3 d = Vector3.ClampMagnitude((joyNow - joyStart) / radius, 1f);
                moveInput = new Vector3(d.x, 0, d.y);
                if (touch.phase == TouchPhase.Ended || touch.phase == TouchPhase.Canceled) joyFinger = -1;
            }
        }
        if (Input.touchCount == 0) joyFinger = -1;
        moveInput = Vector3.ClampMagnitude(moveInput, 1f);
    }

    void Update()
    {
        float dt = Mathf.Min(Time.deltaTime, 0.05f);

        foreach (var m in movers)
        {
            Vector3 next = m.origin + Vector3.right * Mathf.Sin(Time.time * m.speed) * m.range;
            m.delta = next - m.t.position;
            m.t.position = next;
        }
        foreach (var s in spinners) s.Rotate(0, (90 + levelIndex * 30) * dt, 0, Space.World);
        foreach (var c in coins) c.Rotate(0, 180 * dt, 0, Space.World);
        Physics.SyncTransforms();

        if (won) return;
        ReadInput();

        Mover ride = standingOn;
        standingOn = null;
        if (ride != null) player.Move(ride.delta);

        coyote = player.isGrounded ? 0.12f : coyote - dt;
        jumpBuffer -= dt;
        if (player.isGrounded && verticalSpeed < 0) verticalSpeed = -2f;
        if (jumpBuffer > 0 && coyote > 0)
        {
            verticalSpeed = JumpSpeed;
            jumpBuffer = coyote = 0;
        }
        verticalSpeed -= Gravity * dt;
        player.Move((moveInput * Speed + Vector3.up * verticalSpeed) * dt);
        if (moveInput.sqrMagnitude > 0.01f) player.transform.rotation = Quaternion.LookRotation(moveInput);

        Vector3 p = player.transform.position;

        for (int i = coins.Count - 1; i >= 0; i--)
        {
            if (Vector3.Distance(p, coins[i].position) > 1.3f) continue;
            checkpoint = coins[i].position + Vector3.up * 0.5f;
            Destroy(coins[i].gameObject);
            coins.RemoveAt(i);
            score += 10;
        }

        foreach (var s in spinners)
        {
            Vector3 local = Quaternion.Inverse(s.rotation) * (p - s.position);
            if (Mathf.Abs(local.x) < 3.3f && Mathf.Abs(local.z) < 0.6f && Mathf.Abs(local.y) < 1.1f)
            {
                Respawn();
                break;
            }
        }

        if (p.y < FallLimit) Respawn();
        if (Vector3.Distance(p, finish.position) < 2f) won = true;
    }

    void LateUpdate()
    {
        if (player == null) return;

        // Cek pijakan di bawah kaki supaya pemain ikut terbawa platform bergerak.
        if (player.isGrounded &&
            Physics.Raycast(player.transform.position, Vector3.down, out var hit, 1.4f))
            standingOn = movers.Find(m => m.t == hit.transform);

        Vector3 target = player.transform.position + new Vector3(0, 6, -10);
        cam.position = Vector3.Lerp(cam.position, target, 1 - Mathf.Exp(-8 * Time.deltaTime));
        cam.LookAt(player.transform.position + Vector3.forward * 3);
    }

    void OnGUI()
    {
        int size = Screen.height / 22;
        var label = new GUIStyle(GUI.skin.label) { fontSize = size, fontStyle = FontStyle.Bold };
        var button = new GUIStyle(GUI.skin.button) { fontSize = size };

        GUI.Label(new Rect(size, size / 2, Screen.width, size * 2), MapNames[levelIndex] + "   Skor " + score, label);

        if (!won)
        {
            label.alignment = TextAnchor.MiddleCenter;
            GUI.Label(new Rect(0, Screen.height - size * 2, Screen.width / 2, size * 2), "Geser: gerak", label);
            GUI.Label(new Rect(Screen.width / 2, Screen.height - size * 2, Screen.width / 2, size * 2), "Ketuk: lompat", label);
            return;
        }

        bool last = levelIndex == LevelCount - 1;
        var box = new Rect(Screen.width * 0.3f, Screen.height * 0.35f, Screen.width * 0.4f, Screen.height * 0.18f);
        if (GUI.Button(box, last ? "Tamat keliling Jawa! Main lagi" : "Menang! Level berikutnya", button))
        {
            if (last) score = 0;
            LoadLevel(last ? 0 : levelIndex + 1);
        }
        box.y += box.height + size;
        if (GUI.Button(box, "Ulangi level", button))
        {
            score = levelStartScore;
            LoadLevel(levelIndex);
        }
    }
}
