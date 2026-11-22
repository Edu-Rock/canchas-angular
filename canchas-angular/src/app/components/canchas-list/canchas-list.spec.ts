import { ComponentFixture, TestBed } from '@angular/core/testing';
import { CanchasList } from './canchas-list';

describe('CanchasList', () => {
  let component: CanchasList;
  let fixture: ComponentFixture<CanchasList>;

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [CanchasList],
    }).compileComponents();

    fixture = TestBed.createComponent(CanchasList);
    component = fixture.componentInstance;
    await fixture.whenStable();
  });

  it('should create', () => {
    expect(component).toBeTruthy();
  });
});
