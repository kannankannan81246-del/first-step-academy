import "jsr:@supabase/functions-js/edge-runtime.d.ts";
Deno.serve(async(req:Request)=>{
 if(req.method!=="POST")return new Response("Method not allowed",{status:405});
 const token=Deno.env.get("WHATSAPP_TOKEN"),phoneId=Deno.env.get("WHATSAPP_PHONE_NUMBER_ID"),template=Deno.env.get("WHATSAPP_TEMPLATE_NAME"),language=Deno.env.get("WHATSAPP_LANGUAGE_CODE")??"en";
 if(!token||!phoneId||!template)return Response.json({sent:false,reason:"WhatsApp Cloud API secrets/template are not configured."});
 const b=await req.json().catch(()=>({})),phone=String(b.guardian_phone??"").replace(/\D/g,""),name=String(b.student_name??"").trim(),code=String(b.student_code??"").trim();
 if(phone.length<10||!name||!code)return Response.json({sent:false,reason:"Valid guardian phone, student name and code are required."},{status:400});
 const r=await fetch("https://graph.facebook.com/v22.0/"+phoneId+"/messages",{method:"POST",headers:{"Authorization":"Bearer "+token,"Content-Type":"application/json"},body:JSON.stringify({messaging_product:"whatsapp",to:phone,type:"template",template:{name:template,language:{code:language},components:[{type:"body",parameters:[{type:"text",text:name},{type:"text",text:code}]}]}})});
 const j=await r.json().catch(()=>({}));if(!r.ok)return Response.json({sent:false,reason:j.error?.message??"WhatsApp provider rejected the message."});return Response.json({sent:true,message_id:j.messages?.[0]?.id??null});
});