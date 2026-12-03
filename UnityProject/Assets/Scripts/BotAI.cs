using UnityEngine;

public class BotAI : MonoBehaviour
{
    public Transform target;
    public float health=100, moveSpeed=2.1f, attackDistance=10f, damagePerShot=8f;
    float attackTimer;
    Renderer body;
    void Start(){body=GetComponent<Renderer>();}
    void Update()
    {
        if(!target||health<=0)return;
        Vector3 delta=target.position-transform.position;delta.y=0;
        float distance=delta.magnitude;
        if(distance>5f){Vector3 step=delta.normalized*moveSpeed*Time.deltaTime;transform.position+=step;transform.rotation=Quaternion.Slerp(transform.rotation,Quaternion.LookRotation(delta),5*Time.deltaTime);}
        if(distance<attackDistance)
        {
            attackTimer-=Time.deltaTime;
            if(attackTimer<=0){attackTimer=1.1f;var player=target.GetComponent<FPSController>();if(player)player.TakeDamage(damagePerShot);}
        }
    }
    public void TakeDamage(float amount)
    {
        health=Mathf.Max(0,health-amount);
        if(body)body.material.color=Color.Lerp(Color.red,new Color(.75f,.19f,.15f),health/100f);
        if(health<=0){enabled=false;transform.localScale*=.01f;}
    }
}
