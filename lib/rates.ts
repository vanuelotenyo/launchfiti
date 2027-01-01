// Kenyan tax and pay rates. When a law changes, change it here only. Then change CHECKED and run: npm test
export const CHECKED='1 January 2027'
export const PAYE={bands:[[24000,.10],[32333,.25],[500000,.30],[800000,.325],[Infinity,.35]] as [number,number][],relief:2400,insurance:.15,insuranceMax:5000,pensionMax:30000}
export const NSSF={rate:.06,lower:9000,upper:108000}
export const SHIF={rate:.0275,min:300}
export const LEVY=.015
export const VAT={normal:16,fuel:8}
// A warning shows by itself from the day a rate may be out of date. Remove a line after you update the rate.
export const SOON:{tool:string,from:string,text:string}[]=[
 {tool:'paye-calculator-kenya',from:'2027-02-01',text:'NSSF limits were due to change in February 2027. Check the new limits with NSSF or your HR office until we update this page.'},
 {tool:'vat-calculator-kenya',from:'2027-01-15',text:'The lower 8% VAT on petrol, diesel and kerosene was due to end in mid January 2027. Check with KRA before you use 8%.'}]
