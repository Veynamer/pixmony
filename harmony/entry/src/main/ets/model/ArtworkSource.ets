import { Artwork } from './Models';
export class ArtworkSource implements IDataSource {
  private listeners: DataChangeListener[] = [];
  private rows: Artwork[] = [];
  totalCount(): number { return this.rows.length; }
  getData(index: number): Artwork { return this.rows[index]; }
  replace(rows: Artwork[]): void {
    this.rows = rows;
    this.listeners.forEach((listener: DataChangeListener) => listener.onDataReloaded());
  }
  registerDataChangeListener(listener: DataChangeListener): void { this.listeners.push(listener); }
  unregisterDataChangeListener(listener: DataChangeListener): void {
    this.listeners = this.listeners.filter((value: DataChangeListener) => value !== listener);
  }
}
