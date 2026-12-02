import { enlaceTelefono, enlaceWhatsapp, numeroWhatsapp, whatsappConfigurado } from './recinto.config';

describe('recinto.config (contacto)', () => {
  it('deja solo los dígitos del número de WhatsApp', () => {
    expect(numeroWhatsapp('+51 987 654 321')).toBe('51987654321');
  });

  it('detecta si el número de WhatsApp ya se configuró', () => {
    expect(whatsappConfigurado('51987654321')).toBe(true);
    expect(whatsappConfigurado('51XXXXXXXXX')).toBe(false);
  });

  it('arma el enlace de WhatsApp con el mensaje codificado', () => {
    expect(enlaceWhatsapp('Hola, ¿hay cancha?', '51987654321'))
      .toBe('https://wa.me/51987654321?text=Hola%2C%20%C2%BFhay%20cancha%3F');
  });

  it('arma el enlace de llamada sin espacios', () => {
    expect(enlaceTelefono('+51 987 654 321')).toBe('tel:+51987654321');
  });
});
