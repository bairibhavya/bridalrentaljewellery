export const categories=['All jewellery','Temple','Kundan & Polki','Vaddanam','Jhumkas','Bridal sets'];
export const seedProducts=[
 {id:'VAI-001',name:'Lakshmi Temple Haram',category:'Temple',price:1800,deposit:3000,image:'/images/temple.webp',description:'Traditional antique gold finish with elaborate Lakshmi motifs and intricate layered detailing.',active:true},
 {id:'VAI-002',name:'Emerald Kundan Choker',category:'Kundan & Polki',price:1200,deposit:2500,image:'/images/kundan.webp',description:'A regal emerald and pearl choker with matching earrings.',active:true},
 {id:'VAI-003',name:'Royal Bridal Vaddanam',category:'Vaddanam',price:2200,deposit:4000,image:'/images/vaddanam.webp',description:'An ornate traditional waist belt for a timeless South Indian bridal look.',active:true},
 {id:'VAI-004',name:'Pearl Temple Jhumkas',category:'Jhumkas',price:450,deposit:1000,image:'/images/jhumkas.webp',description:'Sculptural antique gold jhumkas finished with delicate pearl drops.',active:true},
 {id:'VAI-005',name:'Ruby Polki Bridal Set',category:'Bridal sets',price:2600,deposit:5000,image:'/images/polki.webp',description:'An elaborate statement necklace with coordinated bridal accessories.',active:true}
];
export const money=n=>new Intl.NumberFormat('en-IN',{style:'currency',currency:'INR',maximumFractionDigits:0}).format(n);
export const today=()=>new Intl.DateTimeFormat('en-CA',{timeZone:'Asia/Kolkata',year:'numeric',month:'2-digit',day:'2-digit'}).format(new Date());
export function addDays(d,n){const x=new Date(d+'T00:00:00Z');x.setUTCDate(x.getUTCDate()+n);return x.toISOString().slice(0,10)}
export const validDates=(s,e)=>/^\d{4}-\d{2}-\d{2}$/.test(s)&&/^\d{4}-\d{2}-\d{2}$/.test(e)&&e>=s;
export const days=(s,e)=>validDates(s,e)?Math.round((Date.parse(e)-Date.parse(s))/86400000)+1:0;
export const overlaps=(a,b,c,d)=>a<=d&&b>=c;
export function blocks(b,s,e){return b.status==='picked_up'||(b.status==='confirmed'&&overlaps(b.start,b.end,s,e))}
export function availability(p,bookings,s,e){if(!p.active)return 'Maintenance';if(!validDates(s,e))return 'Select dates';const records=bookings.filter(b=>b.product_id===p.id);if(records.some(b=>b.status==='picked_up'&&b.end<today()))return 'Overdue';if(records.some(b=>b.status==='picked_up'))return 'Rented out';return records.some(b=>blocks(b,s,e))?'Booked':'Available'}
export function transition(b,status,bookings,products){const allowed={pending:['confirmed','cancelled'],confirmed:['picked_up','cancelled','returned'],picked_up:['returned']};if(!allowed[b.status]?.includes(status))throw Error('Invalid booking status change');const p=products.find(p=>p.id===b.product_id);if(status==='confirmed'&&(!p?.active||b.end<today()||bookings.some(x=>x.id!==b.id&&x.product_id===b.product_id&&blocks(x,b.start,b.end))))throw Error('Item is unavailable for those dates.');if(status==='picked_up'&&(!p?.active||b.start>today()||b.end<today()||bookings.some(x=>x.id!==b.id&&x.product_id===b.product_id&&x.status==='picked_up')))throw Error('Pickup requires an active item and a current confirmed reservation.');return {...b,status}}
