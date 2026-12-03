using UnityEngine;

[RequireComponent(typeof(CharacterController))]
public class FPSController : MonoBehaviour
{
    public float health=100, moveSpeed=5.5f, lookSensitivity=.12f;
    public Camera playerCamera;
    public float yaw, pitch;
    CharacterController controller;
    float verticalVelocity;
    Vector2 moveInput;
    int lookFinger=-1;
    Vector2 lastLook;
    float fireCooldown;
    int ammo=30;

    void Start()
    {
        controller=GetComponent<CharacterController>();
        controller.height=1.8f; controller.radius=.34f; controller.center=new Vector3(0,.9f,0);
        var cam=new GameObject("First Person Camera").AddComponent<Camera>();
        cam.transform.SetParent(transform);cam.transform.localPosition=new Vector3(0,1.58f,0);cam.transform.localRotation=Quaternion.identity;playerCamera=cam;
        var gun=GameObject.CreatePrimitive(PrimitiveType.Cube);gun.name="Rifle View Model";gun.transform.SetParent(cam.transform);
        gun.transform.localPosition=new Vector3(.32f,-.27f,.62f);gun.transform.localRotation=Quaternion.identity;gun.transform.localScale=new Vector3(.16f,.18f,.72f);
        gun.GetComponent<Renderer>().material.color=new Color(.12f,.14f,.17f);
        var barrel=GameObject.CreatePrimitive(PrimitiveType.Cylinder);barrel.transform.SetParent(cam.transform);barrel.transform.localPosition=new Vector3(.32f,-.20f,1.02f);barrel.transform.localRotation=Quaternion.Euler(90,0,0);barrel.transform.localScale=new Vector3(.045f,.24f,.045f);barrel.GetComponent<Renderer>().material.color=Color.gray;Destroy(barrel.GetComponent<Collider>());
        Cursor.lockState=CursorLockMode.Locked;
    }

    void Update()
    {
        ReadTouch();
        float h=Input.GetAxisRaw("Horizontal"),v=Input.GetAxisRaw("Vertical");
        Vector3 move=(transform.right*(moveInput.x+h)+transform.forward*(moveInput.y+v))*moveSpeed;
        if(controller.isGrounded) verticalVelocity=-1f;
        if(Input.GetKeyDown(KeyCode.Space)) Jump();
        verticalVelocity+=Physics.gravity.y*Time.deltaTime;
        move.y=verticalVelocity;
        controller.Move(move*Time.deltaTime);
        transform.rotation=Quaternion.Euler(0,yaw,0);
        playerCamera.transform.localRotation=Quaternion.Euler(pitch,0,0);
        fireCooldown-=Time.deltaTime;
        if(Input.GetMouseButton(0)) Fire();
    }

    void ReadTouch()
    {
        moveInput=Vector2.zero;
        for(int i=0;i<Input.touchCount;i++)
        {
            Touch t=Input.GetTouch(i);
            if(t.position.x<Screen.width*.42f)
            {
                Vector2 center=new Vector2(Screen.width*.18f,Screen.height*.22f);
                Vector2 delta=(t.position-center)/(Screen.height*.14f);
                moveInput=Vector2.ClampMagnitude(delta,1);
            }
            else
            {
                if(t.phase==TouchPhase.Began){lookFinger=t.fingerId;lastLook=t.position;}
                if(t.fingerId==lookFinger && (t.phase==TouchPhase.Moved||t.phase==TouchPhase.Stationary))
                {
                    Vector2 delta=t.position-lastLook;yaw+=delta.x*lookSensitivity;pitch-=delta.y*lookSensitivity;pitch=Mathf.Clamp(pitch,-75,75);lastLook=t.position;
                }
            }
        }
    }

    public void Jump(){if(controller && controller.isGrounded)verticalVelocity=6.2f;}
    public void Fire()
    {
        if(fireCooldown>0||ammo<=0)return;fireCooldown=.12f;ammo--;
        if(Physics.Raycast(playerCamera.transform.position,playerCamera.transform.forward,out RaycastHit hit,80))
        {
            BotAI enemy=hit.collider.GetComponentInParent<BotAI>();if(enemy)enemy.TakeDamage(18);
        }
    }
    public void Reload(){ammo=30;}
    public void TakeDamage(float amount){health=Mathf.Max(0,health-amount);}
}
